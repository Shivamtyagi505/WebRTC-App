import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webrtc_demo_app/join_screen.dart';
import 'package:webrtc_demo_app/provider/webrtc_provider.dart';
import 'package:webrtc_demo_app/service/signaling_service.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => WebrtcProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // signalling server url
  final String websocketUrl = "ws://localhost:8080";

  // generate callerID of local user
  final String selfCallerID = Random()
      .nextInt(999999)
      .toString()
      .padLeft(6, '0');

  @override
  void initState() {
    // init signalling service
    SignallingService.instance.init(
      websocketUrl: websocketUrl,
      selfCallerID: selfCallerID,
    );
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WebRTC Demo App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: JoinScreen(selfCallerId: selfCallerID),
    );
  }
}
