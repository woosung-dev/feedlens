import { UserButton } from "@clerk/nextjs";

export default function DashboardLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <div className="flex h-screen">
      {/* 사이드바 — Ralph Sprint 1에서 구현 */}
      <aside className="hidden md:flex w-64 flex-col border-r bg-gray-50 p-4">
        <h2 className="text-lg font-bold mb-6">FeedLens</h2>
        <nav className="flex flex-col gap-2 text-sm text-gray-600">
          <a href="/dashboard" className="hover:text-black">대시보드</a>
          <a href="/dashboard/platforms" className="hover:text-black">플랫폼 연동</a>
          <a href="/dashboard/channels" className="hover:text-black">채널 관리</a>
          <a href="/dashboard/insights" className="hover:text-black">인사이트</a>
          <a href="/dashboard/content" className="hover:text-black">콘텐츠</a>
          <a href="/dashboard/search" className="hover:text-black">검색</a>
        </nav>
      </aside>

      {/* 메인 컨텐츠 */}
      <div className="flex-1 flex flex-col">
        <header className="flex items-center justify-between border-b px-4 py-3 md:px-6">
          <h1 className="text-lg font-semibold">FeedLens</h1>
          <UserButton />
        </header>
        <main className="flex-1 overflow-y-auto p-4 md:p-6">{children}</main>
      </div>
    </div>
  );
}
