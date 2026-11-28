import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

const stagingWebOptions = FirebaseOptions(
  apiKey: 'AIzaSyDZz0jKk1ov2LJrzn9_MB9yZgEAqnkagIU',
  appId: '1:695219476600:web:3342cef36ad81cabd7f58d',
  messagingSenderId: '695219476600',
  projectId: 'pallijob-staging-34849',
  authDomain: 'pallijob-staging-34849.firebaseapp.com',
  storageBucket: 'pallijob-staging-34849.firebasestorage.app',
);

const productionWebOptions = DefaultFirebaseOptions.web;
