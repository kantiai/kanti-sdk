package com.intellij.openapi.actionSystem;
import com.intellij.openapi.project.Project;
public class AnActionEvent {
    public <T> T getData(DataKey<T> key) { return null; }
    public Project getProject() { return null; }
}
