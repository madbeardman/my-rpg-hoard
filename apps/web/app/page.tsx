import { appName, formatCollectionSize, version } from '@hoard/domain'

export default function Home() {
  return (
    <main className="grid min-h-dvh place-items-center bg-[#faf7ef] p-8 text-[#202e29] dark:bg-[#14221e] dark:text-[#faf5e8]">
      <div className="space-y-4">
        <p className="text-sm font-bold tracking-widest text-[#17634c] uppercase dark:text-[#9ee6c7]">
          {process.env.NODE_ENV === 'development' ? 'Development' : 'Production'}
        </p>
        <h1 className="text-5xl font-bold tracking-tight sm:text-7xl">{appName}</h1>
        <p className="text-xl sm:text-2xl">Your RPG collection. In your pocket.</p>
        <p className="pt-6">Version {version}  ·  {formatCollectionSize(0)}</p>
      </div>
    </main>
  )
}
