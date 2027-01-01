export function total(samples) {
  let hash = 2166136261
  for (const s of samples) {
    hash = Math.imul(hash ^ (s & 255), 16777619)
    hash = Math.imul(hash ^ (s >>> 8 & 255), 16777619)
  }
  return samples.length + " " + (hash >>> 0)
}
export function check(samples, reference) {
  const [id, ...want] = reference.split(" ")
  const got = total(samples)
  if (got !== want.join(" ")) throw new Error("Line " + id + " got " + got + ", expected " + reference)
}
export async function proof(say, lines, expected) {
  if (lines.length !== 50 || expected.length !== 50) throw new Error("Missing fixtures")
  for (let i = 0; i < lines.length; i++) check(await say(lines[i]), expected[i])
  return "50/50"
}
