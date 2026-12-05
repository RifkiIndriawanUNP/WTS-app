select u.email, p.*
from auth.users u
join public.profiles p on p.id = u.id
where u.email like 'dev%@nusaputra.ac.id'
order by u.email;