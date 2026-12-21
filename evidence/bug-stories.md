# Bug Stories – SysPet

## Bug 1: Disk Test – fallocate Not Supported

**Error:**
fallocate: fallocate failed: Operation not supported

**Cause:**
The WSL filesystem under /mnt/d did not support fallocate.

**Fix:**
Used dd instead to create the 1GB test file.

**Result:**
The test file was created successfully.

---

## Bug 2: Linux Command in PowerShell

**Error:**
chmod was not recognized as a cmdlet.

**Cause:**
A Linux command was executed in Windows PowerShell.

**Fix:**
Switched to Ubuntu WSL terminal.

**Result:**
Linux commands worked correctly.

---

## Bug 3: GitHub Authentication

**Error:**
GitHub rejected the authentication credentials.

**Cause:**
Invalid or expired authentication credentials.

**Fix:**
Corrected GitHub authentication.

**Result:**
Successfully pushed changes to GitHub.
