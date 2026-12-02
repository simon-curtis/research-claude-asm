import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.Address;
import ghidra.program.model.listing.Function;
import ghidra.program.model.pcode.HighFunction;
import ghidra.program.model.symbol.Symbol;
import java.io.FileWriter;
import java.util.ArrayList;
import java.util.List;

public class ExportAnalysis extends GhidraScript {

    private static String quote(String s) {
        if (s == null) return "null";
        StringBuilder b = new StringBuilder("\"");
        for (char c : s.toCharArray()) {
            switch (c) {
                case '"': b.append("\\\""); break;
                case '\\': b.append("\\\\"); break;
                case '\n': b.append("\\n"); break;
                case '\r': break;
                case '\t': b.append("\\t"); break;
                default:
                    if (c < 0x20) b.append(String.format("\\u%04x", (int) c));
                    else b.append(c);
            }
        }
        return b.append('"').toString();
    }

    private Function ensureFunction(String name) throws Exception {
        List<Symbol> syms = getSymbols(name, null);
        if (syms.isEmpty()) return null;
        Address at = syms.get(0).getAddress();
        Function f = getFunctionAt(at);
        if (f == null) {
            disassemble(at);
            f = createFunction(at, name);
        }
        return f;
    }

    @Override
    public void run() throws Exception {
        String[] args = getScriptArgs();
        String outPath = args[0];
        DecompInterface decomp = new DecompInterface();
        decomp.openProgram(currentProgram);
        List<String> entries = new ArrayList<>();
        for (int i = 1; i < args.length; i++) {
            String name = args[i];
            Function f = ensureFunction(name);
            if (f == null) {
                entries.add(quote(name) + ": null");
                continue;
            }
            List<String> callees = new ArrayList<>();
            for (Function c : f.getCalledFunctions(monitor)) callees.add(quote(c.getName()));
            DecompileResults r = decomp.decompileFunction(f, 120, monitor);
            String c = r.getDecompiledFunction() != null ? r.getDecompiledFunction().getC() : null;
            HighFunction hf = r.getHighFunction();
            int params = hf != null ? hf.getFunctionPrototype().getNumParams() : -1;
            String err = r.getErrorMessage();
            entries.add(quote(name) + ": {"
                + "\"entry\": " + quote(f.getEntryPoint().toString()) + ", "
                + "\"body_bytes\": " + f.getBody().getNumAddresses() + ", "
                + "\"callees\": [" + String.join(", ", callees) + "], "
                + "\"params\": " + params + ", "
                + "\"error\": " + quote(err == null || err.isEmpty() ? null : err) + ", "
                + "\"c\": " + quote(c) + "}");
        }
        try (FileWriter w = new FileWriter(outPath)) {
            w.write("{\"functions\": {\n" + String.join(",\n", entries) + "\n}}\n");
        }
        decomp.dispose();
    }
}
