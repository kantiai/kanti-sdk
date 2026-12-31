// The page and an OpenAI-style speech address: POST /v1/audio/speech {"input": "..."} answers with WAV.
import {createServer} from 'node:http'
import {readFile} from 'node:fs/promises'
import {say, wav} from 'kanti-tts'

const page = await readFile(new URL('page.html', import.meta.url))

function send(response, status, type, body) {
  response.writeHead(status, {'Content-Type': type}).end(body)
}

const server = createServer(async (request, response) => {
  const path = request.url.split('?')[0]
  if (request.method === 'GET' && path === '/') return send(response, 200, 'text/html; charset=utf-8', page)
  if (request.method === 'GET' && path === '/v1/models') {
    return send(response, 200, 'application/json', JSON.stringify({object: 'list', data: [{id: 'kanti-tiny', object: 'model', owned_by: 'kanti-ai'}]}))
  }
  if (request.method !== 'POST' || path !== '/v1/audio/speech') return send(response, 404, 'application/json', '{"error":{"message":"not found"}}')
  try {
    let body = ''
    for await (const part of request.setEncoding('utf8')) {
      body += part
      if (body.length > 1 << 20) throw new Error('The text is longer than 1 MB.')
    }
    send(response, 200, 'audio/wav', wav(await say(JSON.parse(body).input)))
  } catch (error) {
    send(response, 400, 'application/json', JSON.stringify({error: {message: error.message, type: 'invalid_request_error'}}))
  }
})

server.listen(Number(process.env.PORT ?? 8254), '127.0.0.1', () => {
  console.log(`Kanti speaks at http://127.0.0.1:${server.address().port}`)
})
