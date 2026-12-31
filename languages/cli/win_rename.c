/* Windows rename() refuses to replace a file. This one replaces it, like POSIX. */
#include <windows.h>
int kanti_rename(const char *from, const char *to) {
    return MoveFileExA(from, to, MOVEFILE_REPLACE_EXISTING) ? 0 : -1;
}
