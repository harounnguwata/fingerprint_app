# 📱 APK Deployment Guide

## 🚨 Important: API Configuration for Different Devices

The app currently connects to your development server at `192.168.175.167:8000`. For the APK to work on other devices, you need to configure the API endpoint.

## 🔧 Solution Options:

### Option 1: Use Your Production Server (Recommended)
1. Deploy your Laravel backend to a public server (Heroku, DigitalOcean, AWS, etc.)
2. Update the `.env` file with your production URL:
   ```
   API_BASE_URL=https://your-production-server.com/api
   ```
3. Build the APK with the production configuration

### Option 2: Use ngrok for Testing (Quick Solution)
1. Install ngrok: `npm install -g ngrok`
2. Run your Laravel server: `php artisan serve --host=0.0.0.0 --port=8000`
3. In another terminal, run: `ngrok http 8000`
4. Copy the ngrok URL (e.g., `https://abc123.ngrok.io`)
5. Update `.env` file:
   ```
   API_BASE_URL=https://abc123.ngrok.io/api
   ```
6. Build the APK

### Option 3: Local Network Configuration
If all devices are on the same network:
1. Find your computer's IP: `ipconfig` (Windows) or `ifconfig` (Mac/Linux)
2. Update `.env` file with the correct IP
3. Ensure your Laravel server runs on all interfaces: `php artisan serve --host=0.0.0.0 --port=8000`

## 📦 Building the APK:

### For Development/Testing:
```bash
flutter build apk --debug
```

### For Production:
```bash
flutter build apk --release
```

## 🔒 Security Considerations:

1. **HTTPS**: Use HTTPS in production for security
2. **CORS**: Configure CORS in your Laravel backend for your domain
3. **API Keys**: Consider using API keys for authentication
4. **Environment Variables**: Never commit production credentials to git

## 🌐 Backend Deployment Options:

### Free Options:
- **Heroku**: Easy deployment for Laravel
- **Railway**: Simple deployment platform
- **Vercel**: Good for API deployment

### Paid Options:
- **DigitalOcean**: $5/month droplets
- **AWS**: Various pricing options
- **Google Cloud**: Pay-as-you-go

## 📋 Checklist Before Building APK:

- [ ] Backend deployed and accessible
- [ ] API endpoints tested
- [ ] CORS configured
- [ ] Environment variables set
- [ ] SSL certificate installed (for production)
- [ ] Database configured and migrated

## 🚀 Quick ngrok Setup (5 minutes):

1. Install ngrok: `npm install -g ngrok`
2. Start your Laravel server: `php artisan serve --host=0.0.0.0 --port=8000`
3. Run ngrok: `ngrok http 8000`
4. Copy the HTTPS URL from ngrok
5. Update `.env` with the ngrok URL
6. Build APK: `flutter build apk --release`

The APK will now work on any device with internet access!
