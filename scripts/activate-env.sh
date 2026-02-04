#!/bin/bash

# Quick script to activate Python virtual environment

if [ ! -d "venv" ]; then
    echo "❌ Virtual environment not found!"
    echo "   Run: ./scripts/setup-python-env.sh"
    exit 1
fi

echo "🔌 Activating Python virtual environment..."
source venv/bin/activate
echo "✅ Virtual environment activated"
echo ""
echo "You can now run:"
echo "  python scripts/generate_test_data.py"
echo ""
echo "To deactivate later:"
echo "  deactivate"

