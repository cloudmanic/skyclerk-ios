# Skyclerk iOS

Native SwiftUI app for [Skyclerk](https://skyclerk.com), a simple bookkeeping platform. It runs on iPhone, iPad and foldables, in light and dark.

## Requirements

- Xcode 26 or newer
- [xcodegen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
- iOS 18 or newer on the device

## Getting started

```bash
cp Secrets.example.swift Skyclerk/App/Secrets.swift      # then fill in the values
xcrun simctl create "Skyclerk-Main" "iPhone 17 Pro"      # the simulator the Makefile uses
make demo                                                # sample data, no network
```

`make run` uses the production server with real data. `make run SERVER=local` uses a server on this Mac at port 9090. Start that server with `tools/local-backend/start.sh`.

To work in Xcode, run `make open`. The project is generated from `project.yml`; change that file, not the project.

## Commands

| Command | Description |
|---|---|
| `make build` | Build for the simulator |
| `make run` | Build and launch |
| `make demo` | Launch on sample data |
| `make gallery` | Launch the component gallery |
| `make test` | Unit tests |
| `make uitest` | UI tests |
| `make typecheck` | Fast check without a full build |
| `make logs` | Stream the app's logs |
| `scripts/shot.sh phone file.png` | Launch on sample data and save a picture (`phone`, `duo`, `pad`) |
| `make clean` | Remove build output |

Choose another simulator with `SIMULATOR=<name>` or `SIMULATOR_ID=<UDID>`.

## Secrets

`Skyclerk/App/Secrets.swift` holds the OAuth client id and the Mixpanel token. It is compiled into the app and never committed. An automated build has to write that file, in the shape of `Secrets.example.swift`, before building.

## More

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): how the app is built, its components, and how to work on it

## License

Copyright 2026 Cloudmanic Labs, LLC. All rights reserved.
