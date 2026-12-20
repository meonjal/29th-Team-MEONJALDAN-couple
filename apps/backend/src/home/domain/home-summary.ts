export const HOME_HIGHLIGHT_TYPES = ['DIARY', 'HEART'] as const;
export type HomeHighlightType = (typeof HOME_HIGHLIGHT_TYPES)[number];

export interface HomeHighlightProps {
  readonly type: HomeHighlightType;
  readonly message: string;
  readonly ctaLabel: string;
  readonly targetId: string;
}

export interface HomeSummaryProps {
  readonly myName: string;
  readonly partnerName: string;
  readonly daysTogether: number;
  readonly unreadNotificationCount: number;
  readonly myCharacterAssetKey: string;
  readonly partnerCharacterAssetKey: string;
  readonly latestHighlight: HomeHighlightProps | null;
}

export class HomeSummary {
  readonly myName: string;
  readonly partnerName: string;
  readonly daysTogether: number;
  readonly unreadNotificationCount: number;
  readonly myCharacterAssetKey: string;
  readonly partnerCharacterAssetKey: string;
  readonly latestHighlight: HomeHighlightProps | null;

  private constructor(props: HomeSummaryProps) {
    this.myName = props.myName;
    this.partnerName = props.partnerName;
    this.daysTogether = props.daysTogether;
    this.unreadNotificationCount = props.unreadNotificationCount;
    this.myCharacterAssetKey = props.myCharacterAssetKey;
    this.partnerCharacterAssetKey = props.partnerCharacterAssetKey;
    this.latestHighlight = props.latestHighlight
      ? { ...props.latestHighlight }
      : null;
  }

  static create(props: HomeSummaryProps): HomeSummary {
    const myName = props.myName.trim();
    const partnerName = props.partnerName.trim();
    if (!myName || !partnerName) {
      throw new Error('커플 이름은 비어 있을 수 없습니다.');
    }
    if (!Number.isInteger(props.daysTogether) || props.daysTogether < 1) {
      throw new Error('함께한 일수는 1 이상의 정수여야 합니다.');
    }
    if (
      !Number.isInteger(props.unreadNotificationCount) ||
      props.unreadNotificationCount < 0
    ) {
      throw new Error('미읽음 알림 수는 0 이상의 정수여야 합니다.');
    }
    if (
      !props.myCharacterAssetKey.trim() ||
      !props.partnerCharacterAssetKey.trim()
    ) {
      throw new Error('캐릭터 에셋 키는 비어 있을 수 없습니다.');
    }
    const latestHighlight = props.latestHighlight
      ? HomeSummary.validateHighlight(props.latestHighlight)
      : null;

    return new HomeSummary({
      myName,
      partnerName,
      daysTogether: props.daysTogether,
      unreadNotificationCount: props.unreadNotificationCount,
      myCharacterAssetKey: props.myCharacterAssetKey.trim(),
      partnerCharacterAssetKey: props.partnerCharacterAssetKey.trim(),
      latestHighlight,
    });
  }

  static reconstitute(props: HomeSummaryProps): HomeSummary {
    return new HomeSummary(props);
  }

  dismissHighlight(): HomeSummary {
    if (!this.latestHighlight) return this;
    return new HomeSummary({
      myName: this.myName,
      partnerName: this.partnerName,
      daysTogether: this.daysTogether,
      unreadNotificationCount: this.unreadNotificationCount,
      myCharacterAssetKey: this.myCharacterAssetKey,
      partnerCharacterAssetKey: this.partnerCharacterAssetKey,
      latestHighlight: null,
    });
  }

  private static validateHighlight(
    highlight: HomeHighlightProps,
  ): HomeHighlightProps {
    const message = highlight.message.trim();
    const ctaLabel = highlight.ctaLabel.trim();
    const targetId = highlight.targetId.trim();
    if (!message || !ctaLabel || !targetId) {
      throw new Error('말풍선 소식 항목은 비어 있을 수 없습니다.');
    }
    return {
      type: highlight.type,
      message,
      ctaLabel,
      targetId,
    };
  }
}
