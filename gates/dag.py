"""Call-graph gate: the graph must match the contract's allowed edges, be acyclic, and fit the stack bound.

Usage: dag.py <static.json> <contract.json> [ghidra.json]
"""
import json
import sys


def topo_order(graph):
    indeg = {n: 0 for n in graph}
    for n, outs in graph.items():
        for m in outs:
            indeg[m] = indeg.get(m, 0) + 1
    ready = sorted(n for n, d in indeg.items() if d == 0)
    order = []
    while ready:
        n = ready.pop()
        order.append(n)
        for m in graph.get(n, []):
            indeg[m] -= 1
            if indeg[m] == 0:
                ready.append(m)
    return order if len(order) == len(indeg) else None


def peak_stack(fns, order):
    usage = {}
    for name in reversed(order):
        info = fns[name]
        u = info["frame"]
        for site in info["call_sites"]:
            u = max(u, site["depth"] + 8 + usage.get(site["callee"], 0))
        usage[name] = u
    return usage


def main():
    static = json.load(open(sys.argv[1]))
    contract = json.load(open(sys.argv[2]))
    fns = static["functions"]
    allowed = contract.get("calls", {})
    problems = []
    graph = {n: list(info["calls"]) for n, info in fns.items()}
    if allowed != "*":
        for caller, callees in graph.items():
            for callee in callees:
                if callee not in allowed.get(caller, []):
                    problems.append(f"{caller} calls {callee}; the contract allows {caller} -> {allowed.get(caller, []) or 'nothing'}")
    entry = contract.get("entry")
    if entry in graph:
        reached, stack = set(), [entry]
        while stack:
            n = stack.pop()
            if n not in reached:
                reached.add(n)
                stack.extend(graph.get(n, []))
        for need in contract.get("must_reach", []):
            if need not in reached:
                problems.append(f"{entry} never reaches {need}; the contract requires using it")
    order = topo_order(graph)
    if order is None:
        problems.append("the call graph has a cycle (recursion is forbidden)")
    else:
        usage = peak_stack(fns, order)
        roots = [entry] if entry in fns else list(fns)
        peak = max(usage[r] for r in roots)
        limit = contract["stack_limit"]
        if peak > limit:
            worst = max(roots, key=lambda r: usage[r])
            problems.append(f"peak stack {peak} bytes (via {worst}) exceeds the {limit}-byte bound")
    if len(sys.argv) > 3:
        ghidra = json.load(open(sys.argv[3]))
        for name in fns:
            g = ghidra["functions"].get(name)
            if g is None:
                continue
            gcalls = sorted(c for c in g["callees"] if c in fns)
            if gcalls != sorted(graph[name]):
                problems.append(f"{name}: Ghidra recovers calls {gcalls} but the static analyzer recovers {sorted(graph[name])}")
    if problems:
        print("GATE FAILED: dag")
        for p in problems:
            print("  " + p)
        sys.exit(1)


if __name__ == "__main__":
    main()
