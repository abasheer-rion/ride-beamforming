"""Small reader and writer for KiCad S-expression files."""
import re

_TOKEN = re.compile(r'\s*(\(|\)|"(?:\\.|[^"\\])*"|[^\s()"]+)')


def parse(text):
    stack, cur = [], []
    for m in _TOKEN.finditer(text):
        t = m.group(1)
        if t == '(':
            stack.append(cur)
            cur = []
        elif t == ')':
            done = cur
            cur = stack.pop()
            cur.append(done)
        else:
            cur.append(t)
    return cur[0] if len(cur) == 1 else cur


def dump(node, indent=0):
    if not isinstance(node, list):
        return node
    pad = '\t' * indent
    simple = all(not isinstance(x, list) for x in node)
    if simple:
        return pad + '(' + ' '.join(node) + ')'
    parts = [pad + '(' + ' '.join(x for x in _head(node))]
    for x in node[len(_head(node)):]:
        parts.append(dump(x, indent + 1) if isinstance(x, list) else '\t' * (indent + 1) + x)
    parts.append(pad + ')')
    return '\n'.join(parts)


def _head(node):
    h = []
    for x in node:
        if isinstance(x, list):
            break
        h.append(x)
    return h


def find(node, key):
    return [x for x in node if isinstance(x, list) and x and x[0] == key]


def q(s):
    return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def unq(s):
    return s[1:-1].replace('\\"', '"').replace('\\\\', '\\') if s.startswith('"') else s
