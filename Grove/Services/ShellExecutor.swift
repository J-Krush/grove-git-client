import Foundation

/// Result of a shell command execution.
struct ShellResult: Sendable {
    let exitCode: Int32
    let output: String
    let error: String

    var succeeded: Bool { exitCode == 0 }
}

/// Thread-safe actor for executing shell commands via `Process`.
actor ShellExecutor {
    /// Runs a command and returns the result.
    /// - Parameters:
    ///   - command: The executable path (e.g. "/usr/bin/git").
    ///   - arguments: Arguments to pass.
    ///   - workingDirectory: Optional working directory for the process.
    ///   - environment: Optional additional environment variables.
    func run(
        _ command: String,
        arguments: [String] = [],
        workingDirectory: String? = nil,
        environment: [String: String]? = nil
    ) async throws -> ShellResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: command)
        process.arguments = arguments

        if let workingDirectory {
            process.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
        }

        if let environment {
            var env = ProcessInfo.processInfo.environment
            for (key, value) in environment {
                env[key] = value
            }
            process.environment = env
        }

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        return try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { _ in
                let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

                let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let error = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                continuation.resume(returning: ShellResult(
                    exitCode: process.terminationStatus,
                    output: output,
                    error: error
                ))
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    /// Convenience for running git commands.
    func git(_ arguments: [String], in directory: String? = nil) async throws -> ShellResult {
        try await run(Constants.gitPath, arguments: arguments, workingDirectory: directory)
    }
}
