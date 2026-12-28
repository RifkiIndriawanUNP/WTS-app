"use client";

import { Suspense } from "react";
import { useParams } from "next/navigation";
import ProfilePreview from "../../../../features/profile/preview/profile-preview";

function UserProfile() {
  const { username } = useParams<{
    username: string;
  }>();

  return <ProfilePreview username={username} />;
}

export default function Page() {
  return (
    <Suspense fallback={<p>Memuat profil...</p>}>
      <UserProfile />
    </Suspense>
  );
}