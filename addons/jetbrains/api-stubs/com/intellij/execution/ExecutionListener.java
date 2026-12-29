package com.intellij.execution;
import com.intellij.execution.process.ProcessHandler;
import com.intellij.execution.runners.ExecutionEnvironment;
public interface ExecutionListener {
    default void processStarted(String executorId, ExecutionEnvironment env, ProcessHandler handler) {}
    default void processTerminated(String executorId, ExecutionEnvironment env, ProcessHandler handler, int exitCode) {}
}
