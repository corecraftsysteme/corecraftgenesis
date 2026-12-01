function getCheckStatus(check) {
    const result = String(check?.Result ?? "").toUpperCase();
    const severity = String(check?.Severity ?? "").toUpperCase();

    if (result === "PASS") {
        return {
            className: "status-pass",
            label: severity === "ERROR"
                ? "PASS · Critical Check"
                : "PASS"
        };
    }

    if (result === "FAIL" && severity === "ERROR") {
        return {
            className: "status-error",
            label: "ERROR"
        };
    }

    if (result === "FAIL" && severity === "WARN") {
        return {
            className: "status-warn",
            label: "WARNING"
        };
    }

    return {
        className: "status-neutral",
        label: result || severity || "INFO"
    };
}
