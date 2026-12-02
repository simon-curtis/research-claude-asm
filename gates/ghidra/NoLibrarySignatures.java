import ghidra.app.script.GhidraScript;

public class NoLibrarySignatures extends GhidraScript {
    @Override
    public void run() throws Exception {
        setAnalysisOption(currentProgram, "Apply Data Archives", "false");
        setAnalysisOption(currentProgram, "Function ID", "false");
        setAnalysisOption(currentProgram, "Library Identification", "false");
    }
}
