#!/bin/bash
# Script untuk build Flutter Web dan deploy ke Vercel
# Jalankan: chmod +x deploy.sh && ./deploy.sh

set -e

echo "🚀 KaKo Thai Tea POS - Build & Deploy Script"
echo "============================================"

# 1. Install dependencies
echo "📦 Installing Flutter dependencies..."
flutter pub get

# 2. Build Flutter Web
echo "🔨 Building Flutter Web (release)..."
flutter build web --release --web-renderer canvaskit

echo "✅ Build selesai di: build/web/"

# 3. Deploy ke Vercel
echo "🌐 Deploying ke Vercel..."
if command -v vercel &> /dev/null; then
  vercel --prod
else
  echo "⚠️  Vercel CLI belum terinstall."
  echo "   Install dengan: npm i -g vercel"
  echo "   Lalu jalankan: vercel --prod"
fi

echo ""
echo "🎉 Deployment selesai!"
