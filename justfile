# Default recipe to list available commands
default:
    @just --list

# Build the project
build:
    gleam build

# Run the dev server
run:
    gleam run

# Run tests
test:
    gleam test

# Start development server with hot-reloading
dev:
    gleam run -m lustre/dev start

# Format code
fmt:
    gleam format src/

# Check formatting without modifying files
fmt-check:
    gleam format --check src/

# Clean build artifacts
clean:
    rm -rf build/
