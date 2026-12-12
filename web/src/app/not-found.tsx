import Link from "next/link";
import { NoResultsArt } from "@/components/illustrations";

export default function NotFound() {
  return (
    <main className="grid min-h-screen place-items-center px-6 text-center bg-bg">
      <div className="flex flex-col items-center">
        <NoResultsArt className="mb-6 max-w-[200px]" />
        <h1 className="font-sans text-[30px] font-bold tracking-tight text-ink">Page not found</h1>
        <p className="mt-2 text-[14px] text-ink-3">The path you were looking for doesn&apos;t exist or has moved.</p>
        <Link
          href="/"
          className="mt-6 inline-flex h-9 items-center justify-center rounded-[11px] px-4 text-[13.5px] font-medium clay-button-primary bg-ink text-surface hover:bg-ink/90 transition-all select-none"
        >
          Back to Causway
        </Link>
      </div>
    </main>
  );
}
