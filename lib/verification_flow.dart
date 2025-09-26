import 'dart:io';
import 'package:flutter/material.dart';
import 'sotaid_plugin.dart';
import 'flows/full_verification_flow.dart';
import 'flows/facematch_verification_flow.dart';
import 'flows/liveness_verification_flow.dart';

class SotaIdVerificationFlow extends StatelessWidget {
  final Function(VerificationResponse)? onVerificationComplete;
  final Function(String)? onError;
  final VerificationType verificationType;
  final File? documentFile;
  final SotaIdPlugin plugin;

  const SotaIdVerificationFlow({
    super.key,
    this.onVerificationComplete,
    this.onError,
    required this.verificationType,
    this.documentFile,
    required this.plugin,
  });

  @override
  Widget build(BuildContext context) {
    switch (verificationType) {
      case VerificationType.id:
        return FullVerificationFlow(
          plugin: plugin,
          onVerificationComplete: onVerificationComplete,
          onError: onError,
        );
      case VerificationType.facematch:
        return FacematchVerificationFlow(
          documentFile: documentFile!,
          onVerificationComplete: onVerificationComplete,
          onError: onError,
          plugin: plugin,
        );
      case VerificationType.liveness:
        return LivenessVerificationFlow(
          onVerificationComplete: onVerificationComplete,
          onError: onError,
          plugin: plugin,
        );
    }
  }
}


