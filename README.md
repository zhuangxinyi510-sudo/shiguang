# Shiguang Planet | 拾光星球

**AI-Powered Childhood Memory & Growth Journal**

拾光星球是一款面向家庭的 AI 儿童成长记录应用，探索通过多模态记录、人工智能与成长星球可视化，帮助父母轻松记录和回顾孩子的成长历程。

## About the Project

Shiguang Planet explores how artificial intelligence and multimodal interaction can simplify childhood memory recording and transform fragmented everyday memories into meaningful growth stories.

This repository contains an early development snapshot of the application.

## Core Features

- Multimodal growth recording
- AI-assisted note generation and organization
- Speech recognition and voice interaction
- Interactive memory planet visualization
- Growth timeline and milestone tracking
- Local record storage and media management
- FastAPI-based AI backend
- Anniversary reminders

## Technology Stack

| Layer | Technology |
| --- | --- |
| Frontend | Swift, SwiftUI |
| Backend | Python, FastAPI |
| AI | DeepSeek API |
| Speech Recognition | Apple Speech |
| Audio Processing | AVAudioEngine |
| Data Storage | Local File Repository |
| Development | Xcode |

## System Architecture

```mermaid
flowchart TD
    A[SwiftUI Application] --> B[Domain Logic]
    B --> C[Local Storage]
    B --> D[AI Client]
    D -. Proxy Integration .-> E[FastAPI Backend]
    E --> F[DeepSeek API]
    C --> G[Growth Timeline]
    C --> H[Memory Planet]
```

The architecture represents the intended module relationships. Full integration has not yet been verified.

## Getting Started

Clone the repository:

```bash
git clone https://github.com/zhuangxinyi510-sudo/shiguang.git
```

### Backend

```bash
cd shiguang/Backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Create a local `.env` file:

```env
DEEPSEEK_API_KEY=your_api_key
```

Start the backend:

```bash
uvicorn main:app --reload
```

API documentation:

http://127.0.0.1:8000/docs

### iOS Application

The Swift source files are located in the repository.

A compatible Xcode project configuration may be required. A complete reproducible build has not yet been verified.

## Development Roadmap

- [ ] Improve AI-assisted content organization
- [ ] Optimize voice interaction
- [ ] Enhance memory planet visualization
- [ ] Improve backend security and reliability
- [ ] Add automated testing
- [ ] Improve developer documentation
- [ ] Add application screenshots
- [ ] Confirm open-source licensing

## Contributions

Feedback, bug reports and technical discussions are welcome.

Please use synthetic data when testing and never upload private family information or API credentials.

## License

An open-source license has not yet been confirmed.

## Maintainer

Developed and maintained by [zhuangxinyi510-sudo](https://github.com/zhuangxinyi510-sudo).

## Vision

**Capture little moments. Preserve meaningful memories.**

记录每一个微小瞬间，珍藏每一段成长时光。
