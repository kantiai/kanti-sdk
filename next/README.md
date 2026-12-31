# Next.js pages that read themselves aloud

```sh
npm install kanti-tts-react
```

```jsx
// app/page.jsx, a server component
import { KantiSay } from "kanti-tts-react"

export default function Page() {
  return <KantiSay text="Good morning. This page can talk.">Listen</KantiSay>
}
```

A click reads the text, a second click stops it. The button is in the HTML that your server sends. The voice runs in the visitor's browser: no route, no API key, no bill per word. [Hear it](https://kantiai.com/?utm_source=github_next&utm_medium=listing).

- Everything the package can do, with a hook and a moving mouth: [kanti-tts-react](../react/README.md)
- A finished page to start from: [example](example/)

[![Deploy with Vercel](https://vercel.com/button)](https://vercel.com/new/clone?repository-url=https%3A%2F%2Fgithub.com%2Fkantiai%2Fkanti-sdk%2Ftree%2Fmain%2Fnext%2Fexample&project-name=read-aloud&repository-name=read-aloud)

Checked in Next.js 16.5 with the App Router, in development and in a production build.
