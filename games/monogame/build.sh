#!/bin/sh
set -eu
sed '/\[AOT.MonoPInvokeCallback/d' unity/Assets/KantiTiny/Runtime/Voice.cs >monogame/Voice.cs
