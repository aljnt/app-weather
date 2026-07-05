# How to Install Flutter and Run Aura Weather on Windows

Since Windows does not recognize the `flutter` command, it means the Flutter SDK is either not installed or is not configured in your system's environment variables (PATH).

Here is the step-by-step guide to set it up:

---

## Step 1: Install Git (Required by Flutter)
If you don't have Git installed, download and install it:
* Go to [git-scm.com/download/win](https://git-scm.com/download/win)
* Download the **64-bit Git for Windows Setup**.
* Run the installer and click **Next** on all default options.

---

## Step 2: Download the Flutter SDK
1. Go to the official Flutter SDK archive: [docs.flutter.dev/release/archive](https://docs.flutter.dev/release/archive) or the setup page: [docs.flutter.dev/get-started/install/windows](https://docs.flutter.dev/get-started/install/windows)
2. Download the latest stable Flutter SDK `.zip` file.
3. Create a folder in your `C:` drive named `src` (e.g., `C:\src`).
4. Extract the downloaded `.zip` file inside `C:\src\`. You should now have a folder at `C:\src\flutter`.
   > ⚠️ **Important:** Do NOT extract Flutter into `C:\Program Files` or any folder that requires Administrator privileges.

---

## Step 3: Add Flutter to Windows PATH Environment Variables
Windows needs to know where the `flutter` command is located:
1. In the Windows Search bar, type **"env"** and select **"Edit the system environment variables"** (Modifier les variables d'environnement système).
2. Click the **"Environment Variables..."** (Variables d'environnement...) button.
3. Under **"User variables for [YourUserName]"** (Variables utilisateur pour...), find the variable named **`Path`** (or `PATH`), select it, and click **"Edit..."** (Modifier...).
4. Click **"New"** (Nouveau) on the right side.
5. Paste the exact path to Flutter's bin directory:  
   `C:\src\flutter\bin`
6. Click **OK** on all windows to save the changes.

---

## Step 4: Verify the Installation
1. Close all open terminals, command prompts, or code editors (like VS Code).
2. Open a **new** PowerShell or Command Prompt.
3. Run the following command to check if it's working:
   ```powershell
   flutter --version
   ```
4. Run the doctor tool to see if you need any other components (like Android Studio or VS Code extensions):
   ```powershell
   flutter doctor
   ```

---

## Step 5: Run Aura Weather
Once the `flutter --version` works, navigate to your weather app folder in a new terminal and run:
```powershell
cd "C:\Users\alaej\Desktop\app weather tallent"
flutter pub get
flutter run
```
