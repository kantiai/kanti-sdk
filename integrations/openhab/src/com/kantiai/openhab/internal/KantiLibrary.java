package com.kantiai.openhab.internal;

import com.kantiai.kanti.Kanti;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.List;
import java.util.Locale;

/** Loads the voice for this computer out of the add-on. */
final class KantiLibrary {
    private KantiLibrary() {
    }

    static void load() {
        String system = System.getProperty("os.name").toLowerCase(Locale.ROOT);
        String machine = System.getProperty("os.arch").toLowerCase(Locale.ROOT);
        String cpu = switch (machine) {
            case "amd64", "x86_64" -> "x64";
            case "aarch64", "arm64" -> "arm64";
            default -> throw new IllegalStateException(
                    "Kanti runs on 64-bit Intel, AMD and ARM computers. This one says it is " + machine + ".");
        };
        List<String> files;
        if (system.startsWith("windows")) {
            files = List.of("win-" + cpu + "/kanti_jni.dll");
        } else if (system.startsWith("mac")) {
            files = List.of("osx-" + cpu + "/libkanti_jni.dylib");
        } else {
            // Debian, Ubuntu and openHABian use the first one, Alpine the second.
            files = List.of("linux-" + cpu + "/libkanti_jni.so", "linux-musl-" + cpu + "/libkanti_jni.so");
        }
        UnsatisfiedLinkError reason = null;
        for (String file : files) {
            try {
                System.setProperty("kanti.library.path", unpack(file).toString());
                Kanti.loadLibrary();
                return;
            } catch (UnsatisfiedLinkError e) {
                if (reason != null) {
                    e.addSuppressed(reason);
                }
                reason = e;
            } catch (IOException e) {
                throw new IllegalStateException("The Kanti voice could not be unpacked: " + e.getMessage(), e);
            }
        }
        throw new IllegalStateException("The Kanti voice does not load on this computer: " + reason.getMessage(), reason);
    }

    private static Path unpack(String file) throws IOException {
        try (InputStream in = KantiLibrary.class.getResourceAsStream("/natives/" + file)) {
            if (in == null) {
                throw new IOException(file + " is missing from the add-on");
            }
            Path copy = Files.createTempFile("kanti-", file.substring(file.lastIndexOf('.')));
            copy.toFile().deleteOnExit();
            Files.copy(in, copy, StandardCopyOption.REPLACE_EXISTING);
            return copy;
        }
    }
}
