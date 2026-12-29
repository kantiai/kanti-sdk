package com.intellij.openapi.editor;

import com.intellij.openapi.util.TextRange;

public interface Document {
    int getLineNumber(int offset);
    int getLineStartOffset(int line);
    int getLineEndOffset(int line);
    String getText(TextRange range);
}
