import ast
from pathlib import Path
ast.parse((Path(__file__).parents[1] / "example/code.py").read_text())
print("CircuitPython recipe syntax OK")
