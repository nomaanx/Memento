/// Models and initial 2027 roadmap/capacity data for all 12 months (Jan–Dec 2027).
class WorkstreamAllocation {
  final String name;
  final double plannedHours;
  final double actualHours;
  final String milestoneFocus;

  const WorkstreamAllocation({
    required this.name,
    required this.plannedHours,
    this.actualHours = 0,
    required this.milestoneFocus,
  });

  WorkstreamAllocation copyWith({
    double? plannedHours,
    double? actualHours,
    String? milestoneFocus,
  }) {
    return WorkstreamAllocation(
      name: name,
      plannedHours: plannedHours ?? this.plannedHours,
      actualHours: actualHours ?? this.actualHours,
      milestoneFocus: milestoneFocus ?? this.milestoneFocus,
    );
  }
}

class MonthlyPlan2027 {
  final String monthKey; // e.g. '2027-01'
  final String title; // e.g. 'January 2027'
  final String theme;
  final int workingDays;
  final int recoverySundays;
  final double dailyHoursTarget;
  final List<WorkstreamAllocation> allocations;

  const MonthlyPlan2027({
    required this.monthKey,
    required this.title,
    required this.theme,
    required this.workingDays,
    required this.recoverySundays,
    this.dailyHoursTarget = 11.0,
    required this.allocations,
  });

  double get availableCapacityHours => workingDays * dailyHoursTarget;

  double get allocatedHours =>
      allocations.fold(0.0, (sum, a) => sum + a.plannedHours);

  double get actualHours =>
      allocations.fold(0.0, (sum, a) => sum + a.actualHours);

  double get remainingCapacity => availableCapacityHours - allocatedHours;

  bool get isOverAllocated => allocatedHours > availableCapacityHours;

  bool get isUnderAllocated => allocatedHours < availableCapacityHours;

  double get completionPercentage => allocatedHours <= 0
      ? 0.0
      : ((actualHours / allocatedHours) * 100).clamp(0.0, 100.0);
}

class Annual2027PlanRepository {
  Annual2027PlanRepository._();

  static List<MonthlyPlan2027> buildInitial12Months() {
    return [
      MonthlyPlan2027(
        monthKey: '2027-01',
        title: 'January 2027',
        theme: 'Foundation and execution',
        workingDays: 26,
        recoverySundays: 5,
        allocations: const [
          WorkstreamAllocation(
            name: 'SignalFoundry',
            plannedHours: 137,
            milestoneFocus: 'Prospecting, outreach, discovery calls, proposals & delivery',
          ),
          WorkstreamAllocation(
            name: 'Vela',
            plannedHours: 60,
            milestoneFocus: 'Architecture, event ingestion, tenant isolation & pilot prep',
          ),
          WorkstreamAllocation(
            name: 'Internal ERP',
            plannedHours: 20,
            milestoneFocus: 'Requirements, DB, auth, initial CRM & project foundation',
          ),
          WorkstreamAllocation(
            name: 'Atlas',
            plannedHours: 12,
            milestoneFocus: 'Initial buyer research, market selection & problem validation',
          ),
          WorkstreamAllocation(
            name: 'Relay',
            plannedHours: 6,
            milestoneFocus: 'Identify one valuable automation workflow',
          ),
          WorkstreamAllocation(
            name: 'Sentinel',
            plannedHours: 2,
            milestoneFocus: 'Competitor and overlap research',
          ),
          WorkstreamAllocation(
            name: 'SignalOS',
            plannedHours: 3,
            milestoneFocus: 'Improve lead enrichment and sales workflows',
          ),
          WorkstreamAllocation(
            name: 'SignalDesk',
            plannedHours: 4,
            milestoneFocus: 'Fix persistence, blocker, Ambrose and routine functionality',
          ),
          WorkstreamAllocation(
            name: 'Weekly/monthly reviews',
            plannedHours: 3,
            milestoneFocus: 'Weekly reviews and monthly reconciliation',
          ),
          WorkstreamAllocation(
            name: 'BCA academics',
            plannedHours: 39,
            milestoneFocus: 'Core coursework and exam preparation',
          ),
        ],
      ),
      _month('2027-02', 'February 2027', 'Vela and ERP foundations', 24, 4,
          sf: 120, vela: 54, erp: 24, atlas: 12, relay: 8, sentinel: 4, os: 4, desk: 4, rev: 3, bca: 31),
      _month('2027-03', 'March 2027', 'First validation milestones', 27, 4,
          sf: 140, vela: 56, erp: 26, atlas: 14, relay: 10, sentinel: 4, os: 5, desk: 4, rev: 3, bca: 35),
      _month('2027-04', 'April 2027', 'Atlas MVP preparation', 26, 4,
          sf: 135, vela: 48, erp: 24, atlas: 20, relay: 8, sentinel: 2, os: 5, desk: 3, rev: 3, bca: 38),
      _month('2027-05', 'May 2027', 'Atlas MVP and ERP usability', 26, 5,
          sf: 135, vela: 44, erp: 26, atlas: 24, relay: 8, sentinel: 2, os: 5, desk: 2, rev: 3, bca: 37),
      _month('2027-06', 'June 2027', 'Mid-year review and Relay', 26, 4,
          sf: 135, vela: 44, erp: 22, atlas: 18, relay: 16, sentinel: 2, os: 6, desk: 4, rev: 4, bca: 35),
      _month('2027-07', 'July 2027', 'Product consolidation', 27, 4,
          sf: 145, vela: 50, erp: 24, atlas: 16, relay: 12, sentinel: 2, os: 6, desk: 2, rev: 3, bca: 37),
      _month('2027-08', 'August 2027', 'SignalOS and operating systems', 26, 5,
          sf: 135, vela: 46, erp: 20, atlas: 14, relay: 14, sentinel: 2, os: 14, desk: 2, rev: 3, bca: 36),
      _month('2027-09', 'September 2027', 'ERP and enterprise readiness', 26, 4,
          sf: 135, vela: 48, erp: 28, atlas: 12, relay: 10, sentinel: 2, os: 8, desk: 2, rev: 3, bca: 38),
      _month('2027-10', 'October 2027', 'Vela pilot consolidation', 26, 5,
          sf: 135, vela: 56, erp: 20, atlas: 10, relay: 10, sentinel: 2, os: 8, desk: 2, rev: 3, bca: 40),
      _month('2027-11', 'November 2027', 'Commercial and operational improvement', 26, 4,
          sf: 140, vela: 50, erp: 22, atlas: 10, relay: 8, sentinel: 2, os: 8, desk: 2, rev: 3, bca: 41),
      _month('2027-12', 'December 2027', 'Annual review and 2028 preparation', 27, 4,
          sf: 145, vela: 48, erp: 20, atlas: 10, relay: 8, sentinel: 2, os: 8, desk: 6, rev: 6, bca: 44),
    ];
  }

  static MonthlyPlan2027 _month(
    String key,
    String title,
    String theme,
    int workingDays,
    int recoverySundays, {
    required double sf,
    required double vela,
    required double erp,
    required double atlas,
    required double relay,
    required double sentinel,
    required double os,
    required double desk,
    required double rev,
    required double bca,
  }) {
    return MonthlyPlan2027(
      monthKey: key,
      title: title,
      theme: theme,
      workingDays: workingDays,
      recoverySundays: recoverySundays,
      allocations: [
        WorkstreamAllocation(name: 'SignalFoundry', plannedHours: sf, milestoneFocus: theme),
        WorkstreamAllocation(name: 'Vela', plannedHours: vela, milestoneFocus: theme),
        WorkstreamAllocation(name: 'Internal ERP', plannedHours: erp, milestoneFocus: theme),
        WorkstreamAllocation(name: 'Atlas', plannedHours: atlas, milestoneFocus: theme),
        WorkstreamAllocation(name: 'Relay', plannedHours: relay, milestoneFocus: theme),
        WorkstreamAllocation(name: 'Sentinel', plannedHours: sentinel, milestoneFocus: theme),
        WorkstreamAllocation(name: 'SignalOS', plannedHours: os, milestoneFocus: theme),
        WorkstreamAllocation(name: 'SignalDesk', plannedHours: desk, milestoneFocus: theme),
        WorkstreamAllocation(name: 'Weekly/monthly reviews', plannedHours: rev, milestoneFocus: 'Reviews'),
        WorkstreamAllocation(name: 'BCA academics', plannedHours: bca, milestoneFocus: 'Academics'),
      ],
    );
  }
}
