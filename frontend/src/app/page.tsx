import Link from "next/link";

export default function LandingPage() {
  return (
    <main className="flex flex-col items-center justify-center min-h-screen px-4">
      <h1 className="text-4xl md:text-6xl font-bold text-center mb-4">
        FeedLens
      </h1>
      <p className="text-lg md:text-xl text-gray-600 text-center max-w-2xl mb-8">
        YouTube, Threads, Instagram, LinkedIn 콘텐츠를 자동 수집하고
        AI로 요약하는 인사이트 플랫폼
      </p>
      <div className="flex gap-4">
        <Link
          href="/sign-up"
          className="px-6 py-3 bg-black text-white rounded-lg hover:bg-gray-800 transition"
        >
          시작하기
        </Link>
        <Link
          href="/sign-in"
          className="px-6 py-3 border border-gray-300 rounded-lg hover:bg-gray-50 transition"
        >
          로그인
        </Link>
      </div>
    </main>
  );
}
