import com.kantiai.kmp.KantiTts
import java.io.File
import kotlinx.coroutines.runBlocking

fun main() = runBlocking {
    val text = File("../sentences.txt").readLines()
    val want = File("../expected.txt").readLines()
    val match = (0 until 50).count { i ->
        val pcm = KantiTts.say(text[i])
        var sum = 2166136261u
        for (sample in pcm) {
            sum = (sum xor (sample.toInt() and 0xFF).toUInt()) * 16777619u
            sum = (sum xor (sample.toInt() ushr 8 and 0xFF).toUInt()) * 16777619u
        }
        "${i + 1} ${pcm.size} $sum" == want[i].trim()
    }
    println("$match of 50 sentences match, sample for sample")
    check(match == 50)
}
