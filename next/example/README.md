# A Next.js page that reads itself aloud

A story, a face and one button. Press it, and the page speaks. The voice runs in the visitor's browser, so there is no server route, no API key and no bill per word.

[![Deploy with Vercel](https://vercel.com/button)](https://vercel.com/new/clone?repository-url=https%3A%2F%2Fgithub.com%2Fkantiai%2Fkanti-sdk%2Ftree%2Fmain%2Fnext%2Fexample&project-name=read-aloud&repository-name=read-aloud)

```sh
npx create-next-app@latest read-aloud --example https://github.com/kantiai/kanti-sdk/tree/main/next/example
cd read-aloud
npm run dev
```

Put your own text in `app/page.tsx`. It stays a server component. The button and the face are in `app/listen.tsx`.

Made with [kanti-tts-react](https://www.npmjs.com/package/kanti-tts-react) by [Kanti AI](https://kantiai.com/?utm_source=vercel&utm_medium=template). English only. App Router, TypeScript, no other packages.
