package com.intellij.openapi.editor.markup;
public interface RangeHighlighter {
    boolean isValid();
    Object getErrorStripeTooltip();
    int getStartOffset();
    int getEndOffset();
}
