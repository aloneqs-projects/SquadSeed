# Squad Seed

<p align="center">
  <strong>Keep Squad running. Keep your resources free.</strong>
  <br>
  Lightweight Windows utility for reducing Squad's resource usage while maintaining a server seed connection.
</p>

<p align="center">
  <a href="#english-version">🇬🇧 English version</a>
</p>

---

# 🇵🇱 Polska wersja

## 📖 O projekcie

**Squad Seed** to lekkie narzędzie, stworzone z myślą o graczach seedujących serwery.

Program pozwala ograniczyć wykorzystanie zasobów komputera przez grę, jednocześnie pozostawiając ją uruchomioną i połączoną z serwerem.

Głównym założeniem projektu jest prostota, bezpieczeństwo i minimalna ingerencja w działanie gry.

## ✨ Funkcje

| Funkcja | Opis |
|---|---|
| 🖥️ CPU Limiter | Ogranicza wykorzystanie procesora przez Squad za pomocą Windows Job Objects. |
| 🎮 GPU Monitoring | Wyświetla wykorzystanie GPU oraz pamięci VRAM. |
| 🔇 Audio Muting | Wycisza sesje audio Squada i przywraca ich poprzedni stan. |
| 🔄 Automatic Cleanup | Automatycznie przywraca limit CPU i poprzedni stan audio po zamknięciu terminala. |
| 🟢 NVIDIA Support | Monitoring kart graficznych NVIDIA. |
| 🔴 AMD Support | Monitoring kart graficznych AMD. |

> [!IMPORTANT]
> Ograniczanie GPU nie jest obecnie dostępne. Monitoring GPU ma wyłącznie charakter informacyjny.

## ⚙️ Wymagania

- Windows 11 x64
- PowerShell 5.1 lub nowszy
- Karta graficzna NVIDIA lub AMD
- Odpowiednie sterowniki GPU

## 📥 Instalacja

1. Pobierz repozytorium lub sklonuj je za pomocą Git.
2. Otwórz folder odpowiadający producentowi Twojej karty graficznej:
   - `NVIDIA`
   - `AMD`
3. Uruchom plik `Launch.bat`.
4. Program uruchomi się w oknie terminala.

Nie jest wymagana instalacja dodatkowych bibliotek ani zewnętrznych programów.

## 🚀 Instrukcja użytkowania

### 1. Uruchomienie

1. Uruchom Squad i połącz się z serwerem.
2. Uruchom `Launch.bat` z odpowiedniego folderu.
3. Poczekaj na wyświetlenie menu głównego.

### 2. Menu główne

| Opcja | Działanie |
|:---:|---|
| `1` | Włączenie Seed Mode |
| `2` | Wyłączenie Seed Mode |
| `3` | Wyświetlenie statusu systemu |
| `4` | Zamknięcie aplikacji |

### 3. Włączanie Seed Mode

Wybierz opcję `1`.

Program automatycznie:

- nałoży limit wykorzystania CPU na Squad;
- wyciszy aktualnie istniejące sesje audio gry;
- pozostawi Squad uruchomionego i połączonego z serwerem.

### 4. Wyłączanie Seed Mode

Wybierz opcję `2`.

Program:

- usunie ograniczenie CPU;
- przywróci poprzedni stan wyciszenia obsługiwanych sesji audio.

## 🛡️ Bezpieczeństwo i ograniczenia

- Program nie ingeruje w pamięć gry.
- Nie wykorzystuje DLL Injection ani modyfikacji procesu gry.
- Monitoring GPU nie ingeruje w proces renderowania.
- Seed Mode oddziałuje na procesy Squad, a nie na pozostałe gry.
- Sesje audio utworzone już po aktywacji Seed Mode nie są automatycznie wyciszane.
- Ograniczanie GPU pozostaje poza zakresem obecnej wersji.

Projekt został zaprojektowany tak, aby ograniczać obciążenie komputera bez ingerowania w mechanizmy rozgrywki.

## 📌 Informacje dodatkowe

Squad Seed jest projektem rozwijanym niezależnie i nie jest oficjalnie powiązany z Offworld Industries.

---

<a id="english-version"></a>

# 🇬🇧 English version

## 📖 About

**Squad Seed** is a lightweight utility designed for players who seed game servers.

The program reduces the amount of system resources used by Squad while keeping the game running and connected to the server.

The main goals of this project are simplicity, safety, and minimal interference with the game's operation.

## ✨ Features

| Feature | Description |
|---|---|
| 🖥️ CPU Limiter | Limits Squad's CPU usage using Windows Job Objects. |
| 🎮 GPU Monitoring | Displays GPU utilization and VRAM usage. |
| 🔇 Audio Muting | Mutes Squad's audio sessions and restores their previous mute state. |
| 🔄 Automatic Cleanup | Automatically restores the CPU limit and previous audio state when the terminal is closed. |
| 🟢 NVIDIA Support | GPU monitoring for NVIDIA graphics cards. |
| 🔴 AMD Support | GPU monitoring for AMD graphics cards. |

> [!IMPORTANT]
> GPU limiting is currently unavailable. GPU monitoring is for informational purposes only.

## ⚙️ Requirements

- Windows 11 x64
- PowerShell 5.1 or newer
- NVIDIA or AMD graphics card
- Appropriate GPU drivers

## 📥 Installation

1. Download the repository or clone it using Git.
2. Open the folder matching your graphics card manufacturer:
   - `NVIDIA`
   - `AMD`
3. Run `Launch.bat`.
4. The program will start in a terminal window.

No additional libraries or external programs need to be installed.

## 🚀 Usage

### 1. Getting Started

1. Launch Squad and connect to a server.
2. Run `Launch.bat` from the appropriate folder.
3. Wait for the main menu to appear.

### 2. Main Menu

| Option | Action |
|:---:|---|
| `1` | Enable Seed Mode |
| `2` | Disable Seed Mode |
| `3` | Display system status |
| `4` | Exit the application |

### 3. Enabling Seed Mode

Select option `1`.

The program will automatically:

- apply a CPU usage limit to Squad;
- mute the game's currently existing audio sessions;
- keep Squad running and connected to the server.

### 4. Disabling Seed Mode

Select option `2`.

The program will:

- remove the CPU limit;
- restore the previous mute state of supported audio sessions.

## 🛡️ Safety and Limitations

- The program does not access or modify game memory.
- It does not use DLL injection or modify the game process.
- GPU monitoring does not interfere with the rendering process.
- Seed Mode affects Squad processes only, not other games.
- Audio sessions created after Seed Mode has been enabled are not automatically muted.
- GPU limiting is not included in the current version.

The project is designed to reduce system resource usage without interfering with gameplay mechanics.

## 📌 Additional Information

Squad Seed is an independently developed project and is not officially affiliated with Offworld Industries.
