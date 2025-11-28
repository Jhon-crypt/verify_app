class VerificationResult {
  final String eventType;
  final String sessionId;
  final String? customerId;
  final String? status; // 'passed' or 'failed'
  final String? completedAt;
  final Map<String, dynamic>? verificationResult;
  final Map<String, dynamic>? customerData;

  VerificationResult({
    required this.eventType,
    required this.sessionId,
    this.customerId,
    this.status,
    this.completedAt,
    this.verificationResult,
    this.customerData,
  });

  factory VerificationResult.fromMap(Map<String, dynamic> map) {
    return VerificationResult(
      eventType: map['event_type'] as String? ?? '',
      sessionId: map['session_id'] as String? ?? '',
      customerId: map['customer_id'] as String?,
      status: map['status'] as String?,
      completedAt: map['completed_at'] as String?,
      verificationResult: map['verification_result'] as Map<String, dynamic>?,
      customerData: map['customer_data'] as Map<String, dynamic>?,
    );
  }

  bool get isPassed => status?.toLowerCase() == 'passed';
  bool get isFailed => status?.toLowerCase() == 'failed';
  bool get isCompleted => isPassed || isFailed;
}

