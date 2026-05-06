*FormAI is an AI-powered mobile application designed to analyze squat posture in real time using computer vision and machine learning techniques. The application helps users improve exercise form, reduce injury risk, and track fitness progress directly from a smartphone camera****.

Features
Real-time squat posture analysis using live camera feed
Detection of 33 body landmarks using MediaPipe BlazePose
Joint angle calculation for knees, hips, spine, and ankles
Machine learning–based form classification (Correct / Incorrect)
Audio alerts for incorrect posture detection
AI-powered nutrition and physiotherapy assistant
Workout tracking with reps, BMI, and 1RM calculation
Video upload analysis with posture scoring
Cloud-based backend deployment for remote access
Tech Stack
Frontend
Flutter
Dart
Backend
FastAPI
Python
AI & Computer Vision
MediaPipe BlazePose
Scikit-learn
Random Forest Classifier
OpenCV
NumPy
Pandas
Cloud & Database
Render
Supabase PostgreSQL
AI Chat Integration
Groq LLaMA API
System Workflow
Flutter captures camera frames from the mobile device.
Frames are sent to the FastAPI backend using HTTP requests.
MediaPipe extracts body landmarks from each frame.
Biomechanical features and joint angles are calculated.
The machine learning model classifies the squat posture.
Results and feedback are returned to the mobile application in real time.
Performance
Real-time posture detection
Low-latency frame processing
Optimized mobile performance
Accurate squat form classification
Project Goals
Improve exercise safety using AI
Provide affordable fitness posture guidance
Demonstrate integration of AI with mobile applications
Explore real-time computer vision on mobile devices
Future Improvements
Support for multiple exercises
Personalized workout recommendations
Advanced analytics dashboard
Wearable sensor integration
Offline AI inference on-device


