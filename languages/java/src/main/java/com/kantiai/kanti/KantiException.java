package com.kantiai.kanti;

public class KantiException extends RuntimeException {
    public static final int ERR_INVALID_ARG = -1;
    public static final int ERR_EMPTY_TEXT = -2;
    public static final int ERR_UNSPEAKABLE = -3;
    public static final int ERR_OOM = -4;
    public static final int ERR_ABORTED = -5;
    public static final int ERR_IO = -6;
    public static final int ERR_INTERNAL = -7;

    private final int code;

    public KantiException(int code, String message) {
        super(message);
        this.code = code;
    }

    public int getCode() {
        return code;
    }
}
