# Contributing to Novelly

Thank you for your interest in **Novelly**! 

This repository is maintained by **Samir Khan** ([@samirkhan95](https://github.com/samirkhan95)) primarily as a portfolio and technical showcase of Flutter mobile application architecture.

While this is a showcase repository, constructive feedback, bug reports, and architecture discussions are welcome!

---

## 🐛 Reporting Issues

If you find a bug or have a suggestion to improve the application architecture:

1. Check existing issues on [GitHub Issues](https://github.com/samirkhan95/novelly/issues) to see if it has already been reported.
2. If not, open a new Issue providing:
   - Clear description of the bug or proposal.
   - Steps to reproduce (if reporting a bug).
   - Flutter SDK version & device/emulator details.

---

## 🛠️ Pull Request Process

If you wish to submit a Pull Request:

1. Fork the repository and create a feature branch off `main`:
   ```bash
   git checkout -b feature/your-feature-name
   ```
2. Ensure your code follows Flutter code formatting conventions:
   ```bash
   dart format .
   flutter analyze
   ```
3. Commit your changes with concise commit messages:
   ```bash
   git commit -m "feat: add novel UI component"
   ```
4. Push your branch to your fork and submit a Pull Request against `main`.

---

## 🎨 Code Style & Guidelines

* Follow the official [Effective Dart](https://dart.dev/guides/language/effective-dart) recommendations.
* Keep UI widgets modular and separated from business/network logic (`lib/services/`).
* Maintain clean state handling and zero analyzer warnings (`flutter analyze`).
