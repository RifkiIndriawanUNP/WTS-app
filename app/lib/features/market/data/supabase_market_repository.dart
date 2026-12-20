import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/supabase/failure.dart';
import '../../../core/supabase/storage_urls.dart';
import '../../../core/utils/image_processor.dart';
import '../../auth/domain/user_profile.dart' show UserRole;
import '../../../shared/models/app_user.dart';
import '../domain/market_repository.dart';
import '../domain/product.dart';
import '../domain/product_query.dart';

/// Market online: membaca view `products_public` (aturan tampil di 0006),
/// menulis lewat RPC create_product / extend_product / delete_product /
/// mark_sold, dan tabel saved_products.
///
/// Kategori = tag produk, titik temu = tabel meeting_points; nama dari UI
/// dipetakan ke id (dimuat sekali). Gambar diolah di klien (ImageProcessor):
/// JPEG penuh + thumbnail `{uuid}_t.jpg`, bucket privat `product-images`
/// dengan signed URL. Data penjual dititipkan ke [AppUserRegistry] supaya
/// layar yang memakai `userById(sellerId)` menampilkan penjual sungguhan.
class SupabaseMarketRepository implements MarketRepository {
  SupabaseMarketRepository(this._client, {AppUser? Function()? me}) : _me = me {
    _installRegistry();
  }

  final sb.SupabaseClient _client;
  final AppUser? Function()? _me;

  static const _bucket = 'product-images';
  // Jangan select('*') pada view; sebut kolomnya.
  static const _cols =
      'id, seller_id, seller_username, seller_avatar, seller_prodi, title, '
      'description, listing_type, price, rent_unit, deposit, condition, '
      'defect_note, usage_note, negotiable, meeting_point, status, expires_at, '
      'extension_count, created_at, tags, images';

  final Map<String, Product> _cache = {};
  final Map<String, AppUser> _users = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  Map<String, int>? _tagIds;
  Map<String, int>? _meetingIds;

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const Failure('forbidden', 'Silakan masuk dulu.');
    return id;
  }

  // ------------------------------------------------------------- cache

  void _installRegistry() {
    AppUser? byId(String id) =>
        _users[id] ?? (_me?.call()?.id == id ? _me!.call() : null);
    AppUserRegistry.install(
      byId: byId,
      byUsername: (u) {
        for (final x in _users.values) {
          if (x.username == u) return x;
        }
        final me = _me?.call();
        return me != null && me.username == u ? me : null;
      },
      all: () => _users.values.toList(),
    );
  }

  void _remember(Product p, {String? username, String? avatar, String? prodi}) {
    _cache[p.id] = p;
    if (username != null) {
      _users[p.sellerId] = AppUser(
        id: p.sellerId,
        name: username,
        username: username,
        major: prodi,
        avatarPath: avatar,
        role: UserRole.user,
      );
    }
  }

  List<Product> _snapshot() {
    final list = _cache.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  @override
  Stream<List<Product>> watchProducts() async* {
    yield _snapshot();
    await for (final _ in _changes.stream) {
      yield _snapshot();
    }
  }

  @override
  Product? findById(String id) => _cache[id];

  // -------------------------------------------------------------- baca

  @override
  Future<ProductPage> fetchPage(ProductQuery query) => _guard(() async {
    final f = query.filter;
    var q = _client.from('products_public').select(_cols);

    final text = f.query.trim().replaceAll(RegExp(r'[%*,()\\]'), ' ').trim();
    if (text.isNotEmpty) {
      q = q.or('title.ilike.*$text*,description.ilike.*$text*');
    }
    if (f.category != null) {
      final id = (await _tagMap())[f.category];
      if (id == null) return const ProductPage(items: [], hasMore: false);
      q = q.contains('tag_ids', [id]);
    }
    if (f.type != null) q = q.eq('listing_type', _typeName(f.type!));
    if (f.condition != null) {
      q = q.eq('condition', f.condition == ItemCondition.brandNew ? 'new' : 'used');
    }
    if (f.meetingPoint != null) q = q.eq('meeting_point', f.meetingPoint!);
    if (f.minPrice != null) q = q.gte('price', f.minPrice!);
    if (f.maxPrice != null) q = q.lte('price', f.maxPrice!);
    if (f.onlyAvailable) q = q.eq('status', 'available');
    if (f.onlyNegotiable) q = q.eq('negotiable', true);
    if (f.onlySaved) q = q.eq('is_saved', true);
    if (f.onlyMine) q = q.eq('is_mine', true);
    if (query.sellerUsername != null) {
      q = q.eq('seller_username', query.sellerUsername!);
    }
    // Feed umum: sembunyikan produk kedaluwarsa / diturunkan milikku sendiri
    // (view memperlihatkannya hanya agar bisa diperpanjang/dihapus).
    final listing = !f.onlyMine && query.sellerUsername == null;
    if (listing) {
      final now = DateTime.now().toUtc().toIso8601String();
      q = q
          .inFilter('status', ['available', 'booked', 'sold'])
          .or('status.eq.sold,expires_at.gt.$now');
    }

    final ordered = switch (f.sort) {
      MarketSort.newest => q.order('created_at', ascending: false),
      MarketSort.priceAsc => q.order('price', ascending: true),
      MarketSort.priceDesc => q.order('price', ascending: false),
      MarketSort.endingSoon => q.order('expires_at', ascending: true),
    };
    // Ambil satu baris lebih untuk tahu masih ada halaman berikutnya.
    final rows = await ordered
        .order('id', ascending: true)
        .range(query.offset, query.offset + query.limit);
    final more = rows.length > query.limit;
    final items = await _toProducts(rows.take(query.limit).toList());
    return ProductPage(items: items, hasMore: more);
  });

  @override
  Future<Product?> fetchProduct(String id) => _guard(() async {
    final row = await _client
        .from('products_public')
        .select(_cols)
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      if (_cache.remove(id) != null) _changes.add(null);
      return null;
    }
    return (await _toProducts([row])).first;
  });

  @override
  Future<Set<String>?> fetchSavedIds() => _guard(() async {
    final rows = await _client
        .from('saved_products')
        .select('product_id')
        .eq('user_id', _uid);
    return {for (final r in rows) r['product_id'] as String};
  });

  @override
  Future<void> setSaved(String id, bool saved) => _guard(() async {
    final uid = _uid;
    if (saved) {
      // Hanya hak insert/delete (tanpa update), jadi bukan upsert. Sudah
      // tersimpan (23505) dianggap berhasil.
      try {
        await _client
            .from('saved_products')
            .insert({'user_id': uid, 'product_id': id});
      } on sb.PostgrestException catch (e) {
        if (e.code != '23505') rethrow;
      }
    } else {
      await _client
          .from('saved_products')
          .delete()
          .eq('user_id', uid)
          .eq('product_id', id);
    }
  });

  // ------------------------------------------------------------- tulis

  @override
  Future<Product> createProduct(NewProductInput input) => _guard(() async {
    final tagId = (await _tagMap())[input.category];
    if (tagId == null) throw const Failure('invalid_tag', 'Kategori tidak tersedia.');
    final meetId = (await _meetingMap())[input.meetingPoint];
    if (meetId == null) {
      throw const Failure('invalid_meeting_point', 'Titik temu tidak tersedia.');
    }
    if (input.photoBytesList.isEmpty) {
      throw const Failure('images_required', 'Tambahkan minimal satu gambar.');
    }
    final isService = input.category == 'Jasa';
    final isFree = input.listingType == ListingType.free;
    final isRent = input.listingType == ListingType.rent;

    final uploaded = <String>[];
    final images = <Map<String, dynamic>>[];
    try {
      for (final bytes in input.photoBytesList) {
        if (_sniff(bytes) == null) {
          throw const Failure('invalid_image', 'Gunakan gambar JPG, PNG, atau WebP.');
        }
        if (bytes.length > ImageProcessor.maxInputBytes) {
          throw const Failure('image_too_large', 'Ukuran gambar maksimal 12 MB.');
        }
        final ProcessedImage out;
        try {
          out = await ImageProcessor.process(bytes);
        } on FormatException {
          throw const Failure('invalid_image', 'Gambar tidak bisa dibaca.');
        }
        final base = _uuid();
        const opts = sb.FileOptions(contentType: 'image/jpeg');
        await _client.storage.from(_bucket).uploadBinary('$base.jpg', out.full, fileOptions: opts);
        uploaded.add('$base.jpg');
        await _client.storage.from(_bucket).uploadBinary('${base}_t.jpg', out.thumb, fileOptions: opts);
        uploaded.add('${base}_t.jpg');
        images.add({'path': '$base.jpg', 'w': out.width, 'h': out.height});
      }

      final id = await _client.rpc('create_product', params: {
        'p_title': input.title.trim(),
        'p_description': input.description.trim(),
        'p_listing_type': _typeName(input.listingType),
        'p_price': isFree ? 0 : input.price,
        // Jasa: kondisi selalu baru dan tanpa kekurangan.
        'p_condition': (isService || input.condition == ItemCondition.brandNew) ? 'new' : 'used',
        'p_tag_ids': [tagId],
        'p_images': images,
        'p_rent_unit': isRent ? _rentUnitName(input.rentUnit) : null,
        'p_deposit': isRent ? input.deposit : null,
        'p_defect_note': (isService || input.condition == ItemCondition.brandNew)
            ? null
            : input.defectNote?.trim(),
        'p_negotiable': isFree ? false : input.negotiable,
        'p_meeting_point': meetId,
        'p_usage_note': (input.usageNote ?? '').trim().isEmpty ? null : input.usageNote!.trim(),
      });
      final created = await fetchProduct(id as String);
      if (created == null) {
        throw const Failure('not_found', 'Produk tidak ditemukan setelah dibuat.');
      }
      return created;
    } catch (_) {
      if (uploaded.isNotEmpty) {
        try {
          await _client.storage.from(_bucket).remove(uploaded);
        } catch (_) {}
      }
      rethrow;
    }
  });

  @override
  Future<void> extendProduct(String id) => _guard(() async {
    await _client.rpc('extend_product', params: {'p_product': id});
    await fetchProduct(id);
  });

  @override
  Future<void> deleteProduct(String id) => _guard(() async {
    await _client.rpc('delete_product', params: {'p_product': id});
    if (_cache.remove(id) != null) _changes.add(null);
  });

  @override
  Future<void> setStatus(String id, ProductStatus status) => _guard(() async {
    if (status != ProductStatus.sold) {
      // dipesan / tersedia kembali diatur server lewat penawaran (tahap 7).
      throw const Failure('forbidden', 'Status ini diatur otomatis oleh sistem.');
    }
    await _client.rpc('mark_sold', params: {'p_product': id});
    await fetchProduct(id);
  });

  // ------------------------------------------------------------ pemetaan

  Future<Map<String, int>> _tagMap() async {
    return _tagIds ??= {
      for (final r in await _client
          .from('tags')
          .select('id, name')
          .eq('scope', 'product')
          .eq('is_active', true))
        r['name'] as String: (r['id'] as num).toInt(),
    };
  }

  Future<Map<String, int>> _meetingMap() async {
    return _meetingIds ??= {
      for (final r in await _client
          .from('meeting_points')
          .select('id, name')
          .eq('is_active', true))
        r['name'] as String: (r['id'] as num).toInt(),
    };
  }

  Future<List<Product>> _toProducts(List<Map<String, dynamic>> rows) async {
    final paths = <String>{
      for (final r in rows)
        for (final i in (r['images'] as List? ?? const []))
          if ((i as Map)['path'] != null) i['path'] as String,
    }.toList();
    final urls = <String, String>{};
    if (paths.isNotEmpty) {
      final all = [...paths, ...paths.map(_thumbOf)];
      try {
        final signed = await _client.storage.from(_bucket).createSignedUrls(all, 3600);
        for (final s in signed) {
          if (s.signedUrl.isNotEmpty) urls[s.path] = s.signedUrl;
        }
      } catch (_) {
        try {
          final signed = await _client.storage.from(_bucket).createSignedUrls(paths, 3600);
          for (final s in signed) {
            if (s.signedUrl.isNotEmpty) urls[s.path] = s.signedUrl;
          }
        } catch (_) {} // tampil placeholder
      }
    }
    final out = <Product>[];
    for (final r in rows) {
      final p = _product(r, urls);
      _remember(
        p,
        username: r['seller_username'] as String?,
        avatar: avatarUrl(_client, r['seller_avatar'] as String?),
        prodi: r['seller_prodi'] as String?,
      );
      out.add(p);
    }
    _changes.add(null);
    return out;
  }

  Product _product(Map<String, dynamic> r, Map<String, String> urls) {
    final imgs = (r['images'] as List? ?? const []).cast<Map>();
    final full = <String>[];
    final thumbs = <String>[];
    for (final i in imgs) {
      final path = i['path'] as String;
      final u = urls[path];
      if (u == null) continue;
      full.add(u);
      thumbs.add(urls[_thumbOf(path)] ?? u);
    }
    final tags = (r['tags'] as List? ?? const []).cast<Map>();
    final status = r['status'] as String;
    return Product(
      id: r['id'] as String,
      title: r['title'] as String,
      description: r['description'] as String,
      price: (r['price'] as num).toInt(),
      listingType: switch (r['listing_type']) {
        'rent' => ListingType.rent,
        'free' => ListingType.free,
        _ => ListingType.sell,
      },
      condition: r['condition'] == 'new' ? ItemCondition.brandNew : ItemCondition.used,
      category: tags.isEmpty ? 'Lainnya' : tags.first['name'] as String,
      meetingPoint: (r['meeting_point'] as String?) ?? '-',
      sellerId: r['seller_id'] as String,
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      expiresAt: DateTime.parse(r['expires_at'] as String).toLocal(),
      rentUnit: _rentUnitLabel(r['rent_unit'] as String?),
      deposit: (r['deposit'] as num?)?.toInt(),
      defectNote: r['defect_note'] as String?,
      usageNote: r['usage_note'] as String?,
      negotiable: r['negotiable'] as bool? ?? false,
      imageCount: imgs.length,
      imageUrls: full,
      thumbUrls: thumbs,
      // 'expired' tetap "tersedia" dengan expiresAt lampau: penjual bisa memperpanjang.
      status: switch (status) {
        'booked' => ProductStatus.booked,
        'sold' => ProductStatus.sold,
        _ => ProductStatus.available,
      },
      extensionCount: (r['extension_count'] as num?)?.toInt() ?? 0,
      hidden: status == 'hidden',
    );
  }

  String _typeName(ListingType t) => switch (t) {
    ListingType.rent => 'rent',
    ListingType.free => 'free',
    ListingType.sell => 'sell',
  };

  String? _rentUnitName(String? label) => switch (label) {
    'hari' => 'day',
    'minggu' => 'week',
    'bulan' => 'month',
    'semester' => 'semester',
    _ => null,
  };

  String? _rentUnitLabel(String? unit) => switch (unit) {
    'day' => 'hari',
    'week' => 'minggu',
    'month' => 'bulan',
    'semester' => 'semester',
    _ => null,
  };

  /// {uuid}.jpg -> {uuid}_t.jpg (sama dengan trg_queue_file di 0002).
  String _thumbOf(String path) =>
      path.replaceFirst(RegExp(r'\.(webp|jpg|png)$'), '_t.jpg');

  ({String ext, String mime})? _sniff(Uint8List b) {
    if (b.length > 12) {
      if (b[0] == 0xFF && b[1] == 0xD8) return (ext: 'jpg', mime: 'image/jpeg');
      if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
        return (ext: 'png', mime: 'image/png');
      }
      if (b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
          b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
        return (ext: 'webp', mime: 'image/webp');
      }
    }
    return null;
  }

  String _uuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0F) | 0x40;
    b[8] = (b[8] & 0x3F) | 0x80;
    String h(int from, int to) =>
        b.sublist(from, to).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Failure {
      rethrow;
    } on sb.PostgrestException catch (e) {
      throw mapError(e);
    } on sb.StorageException {
      throw const Failure('upload_failed', 'Gagal mengunggah gambar.');
    } catch (_) {
      throw const Failure('network', 'Periksa koneksi internet lalu coba lagi.');
    }
  }
}
