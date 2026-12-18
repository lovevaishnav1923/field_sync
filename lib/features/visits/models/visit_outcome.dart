enum VisitOutcome {
  interested('Interested'),
  notInterested('Not Interested'),
  followUpRequired('Follow-up Required'),
  saleCompleted('Sale Completed');

  const VisitOutcome(this.label);
  final String label;
}
