"use client";

import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { CauswayMark } from "@/components/illustrations";
import { useMe } from "@/lib/queries";

export default function Home() {
  const router = useRouter();
  const me = useMe();

  useEffect(() => {
    if (me.isError) router.replace("/login");
    if (!me.data) return;
    if (!me.data.orgs.length) return router.replace("/onboarding");
    let last: string | null = null;
    try {
      last = localStorage.getItem("causway-last-org") || localStorage.getItem("strata-last-org");
    } catch {}
    const target = me.data.orgs.find((o) => o.slug === last) ?? me.data.orgs[0];
    let lastChat: string | null = null;
    try {
      lastChat =
        localStorage.getItem(`causway-last-chat-${target.slug}`) ||
        localStorage.getItem(`strata-last-chat-${target.slug}`);
    } catch {}
    if (lastChat) {
      router.replace(`/o/${target.slug}/chat/${lastChat}`);
    } else {
      router.replace(`/o/${target.slug}/chat`);
    }
  }, [me.data, me.isError, router]);

  return (
    <main className="grid min-h-screen place-items-center bg-bg">
      <CauswayMark size={36} className="causway-pulse text-ink" />
    </main>
  );
}
