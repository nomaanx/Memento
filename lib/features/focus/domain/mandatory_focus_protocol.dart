enum FocusProtocolPhase {
  signalFoundry,
  shortBreak,
  products,
  completed,
}

class MandatoryFocusProtocol {
  final FocusProtocolPhase phase;
  final int phase1Minutes;
  final int breakMinutes;
  final int phase3Minutes;
  final String selectedProduct;

  const MandatoryFocusProtocol({
    this.phase = FocusProtocolPhase.signalFoundry,
    this.phase1Minutes = 60,
    this.breakMinutes = 5,
    this.phase3Minutes = 60,
    this.selectedProduct = 'Vela',
  });

  int get completedHours {
    switch (phase) {
      case FocusProtocolPhase.signalFoundry:
      case FocusProtocolPhase.shortBreak:
        return 0;
      case FocusProtocolPhase.products:
        return 1;
      case FocusProtocolPhase.completed:
        return 2;
    }
  }

  MandatoryFocusProtocol advance() {
    switch (phase) {
      case FocusProtocolPhase.signalFoundry:
        return MandatoryFocusProtocol(
          phase: FocusProtocolPhase.shortBreak,
          selectedProduct: selectedProduct,
        );
      case FocusProtocolPhase.shortBreak:
        return MandatoryFocusProtocol(
          phase: FocusProtocolPhase.products,
          selectedProduct: selectedProduct,
        );
      case FocusProtocolPhase.products:
      case FocusProtocolPhase.completed:
        return MandatoryFocusProtocol(
          phase: FocusProtocolPhase.completed,
          selectedProduct: selectedProduct,
        );
    }
  }
}
