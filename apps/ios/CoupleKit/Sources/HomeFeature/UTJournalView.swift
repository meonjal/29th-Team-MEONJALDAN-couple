import DesignSystem
import SwiftUI

/// 기록 탭 / 일기장 (`311:2483` `diary`).
/// 상단 월 타이틀 + 주간 요일 캐러셀(선택 날짜 `ut_date` 원형 사진 뱃지) + 좌측 세로 타임라인 + 우측 질문/사진 카드로 구성한다.
struct UTJournalView: View {
  let records: [UTJournalRecord]
  let selectedDay: Int
  let onSelectDay: (Int) -> Void
  let onSelectRecord: (UTJournalRecord) -> Void
  let onTapQuestion: (UTJournalRecord) -> Void

  private var visibleRecords: [UTJournalRecord] {
    let matched = records.filter { $0.dayOfMonth == selectedDay }
    return matched
  }

  var body: some View {
    ScrollView(.vertical, showsIndicators: false) {
      VStack(alignment: .leading, spacing: Tokens.spacingMd) {
        headerSection

        if visibleRecords.isEmpty {
          emptyDayCard
        } else {
          timelineSection
        }
      }
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.top, Tokens.spacingSm)
      .padding(.bottom, Tokens.spacingXl)
    }
    .background(Tokens.colorBgPage)
  }

  // MARK: - 상단 월 + 주간 요일 캐러셀

  private var headerSection: some View {
    VStack(alignment: .leading, spacing: Tokens.spacingMd) {
      Text(UTSampleData.diaryMonthTitle)
        // tokens-ignore: 피그마 311:2483 상단 월 제목 24pt
        .font(CoupleFont.font(.memomentKkukkukk, size: 24))
        .foregroundStyle(Tokens.colorTextPrimary)

      HStack(spacing: 0) {
        ForEach(UTSampleData.diaryWeekDays) { item in
          let isSelected = item.day == selectedDay
          Button {
            withAnimation(.easeInOut(duration: 0.18)) {
              onSelectDay(item.day)
            }
          } label: {
            VStack(spacing: Tokens.spacingSm) {
              Text(item.weekday)
                .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
                .foregroundStyle(isSelected ? Tokens.colorTextPrimary : Tokens.colorTextSecondary)

              ZStack {
                if isSelected {
                  Color.clear
                    .frame(width: 38, height: 38)
                    .overlay {
                      Image("ut_date")
                        .resizable()
                        .scaledToFill()
                    }
                    .clipShape(Circle())
                    .overlay(
                      Circle()
                        .stroke(Tokens.colorBgInverse, lineWidth: 2)
                    )
                    .overlay(
                      Circle()
                        .fill(Tokens.colorBlackAlpha20)
                    )

                  Text("\(item.day)")
                    .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
                    .foregroundStyle(Tokens.colorTextInverse)
                } else {
                  Circle()
                    .fill(Tokens.colorBgSurface)
                    .frame(width: 38, height: 38)

                  Text("\(item.day)")
                    .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
                    .foregroundStyle(Tokens.colorTextPrimary)
                }
              }
            }
            .frame(maxWidth: .infinity)
          }
          .buttonStyle(.plain)
          .accessibilityLabel("12월 \(item.day)일 \(item.weekday)요일")
        }
      }
    }
  }

  // MARK: - 세로 타임라인 피드

  private var timelineSection: some View {
    VStack(spacing: 0) {
      ForEach(Array(visibleRecords.enumerated()), id: \.element.id) { index, record in
        let isLast = index == visibleRecords.count - 1
        HStack(alignment: .top, spacing: Tokens.spacingCompact) {
          timelineGutter(time: record.timelineTime, isLast: isLast)

          Group {
            if record.kind == .question {
              questionTimelineCard(record)
            } else {
              recordTimelineCard(record)
            }
          }
          .padding(.bottom, isLast ? 0 : Tokens.spacingMd)
        }
      }
    }
    .padding(.top, Tokens.spacingXs)
  }

  private func timelineGutter(time: String, isLast: Bool) -> some View {
    VStack(spacing: Tokens.spacingXs) {
      Text(time)
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeXs))
        .foregroundStyle(Tokens.colorTextSecondary)
        .monospacedDigit()
        .lineLimit(1)
        .frame(width: 40, alignment: .center)

      Circle()
        .fill(Tokens.colorBgInverse)
        .frame(width: 8, height: 8)

      if !isLast {
        Rectangle()
          .fill(Tokens.colorBgMuted)
          .frame(width: 1.5)
          .frame(maxHeight: .infinity)
      } else {
        Spacer(minLength: 0)
      }
    }
    .frame(width: 42)
  }

  // MARK: - 질문 카드

  private func questionTimelineCard(_ record: UTJournalRecord) -> some View {
    VStack(alignment: .leading, spacing: Tokens.spacingCompact) {
      Text(record.authorName)
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
        .foregroundStyle(Tokens.colorTextSecondary)

      Text("Q. \(record.questionPrompt ?? UTSampleData.todayQuestionContent)")
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
        .foregroundStyle(Tokens.colorTextPrimary)
        .fixedSize(horizontal: false, vertical: true)

      VStack(spacing: Tokens.spacingSm) {
        questionShortcutRow(record, author: UTSampleData.myName, dotColor: Tokens.colorBgInverse)
        questionShortcutRow(
          record, author: UTSampleData.partnerName, dotColor: Tokens.colorBorderBrand)
      }
      .padding(.top, Tokens.spacingXxs)
    }
    .padding(Tokens.spacingMd)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: Tokens.radiusXl)
        .fill(Tokens.colorBgSurface)
    )
  }

  private func questionShortcutRow(_ record: UTJournalRecord, author: String, dotColor: Color)
    -> some View
  {
    HStack {
      HStack(spacing: Tokens.spacingSm) {
        Circle()
          .fill(dotColor)
          .frame(width: 8, height: 8)
        Text(author)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextPrimary)
      }

      Spacer()

      Button(action: { onTapQuestion(record) }) {
        HStack(spacing: Tokens.spacingXs) {
          Text("바로 가기")
            .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
          Image(systemName: "chevron.right")
            .font(.system(size: 10, weight: .bold))  // tokens-ignore: Figma 시안 고유 수치
        }
        .foregroundStyle(Tokens.colorTextInverse)
        .padding(.horizontal, Tokens.spacingCompact)
        .padding(.vertical, Tokens.spacingXs + Tokens.spacingXxs)
        .background(Capsule().fill(Tokens.colorBgInverse))
      }
      .buttonStyle(.plain)
    }
    .padding(.horizontal, Tokens.spacingCompact)
    .padding(.vertical, Tokens.spacingSm)
    .background(
      RoundedRectangle(cornerRadius: Tokens.radiusMd)
        .fill(Tokens.colorBgSubtle)
    )
  }

  // MARK: - 사진 / 음성 / 텍스트 기록 카드

  private func recordTimelineCard(_ record: UTJournalRecord) -> some View {
    Button {
      onSelectRecord(record)
    } label: {
      VStack(alignment: .leading, spacing: Tokens.spacingCompact) {
        HStack(spacing: Tokens.spacingXs) {
          Text(record.authorName)
            .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
            .foregroundStyle(Tokens.colorTextPrimary)

          if let location = record.locationLabel {
            Text("· \(location)")
              .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
              .foregroundStyle(Tokens.colorTextSecondary)
          }

          Spacer()
        }

        if !record.localPhotos.isEmpty {
          RecordPhotoStrip(photos: record.localPhotos)
        } else if record.photos.count > 1 {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Tokens.spacingSm) {
              ForEach(Array(record.photos.enumerated()), id: \.offset) { _, photo in
                Color.clear
                  .frame(width: 126, height: 126)
                  .overlay {
                    Image(photo.assetName)
                      .resizable()
                      .scaledToFill()
                  }
                  .clipped()
                  .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusMd))
              }
            }
          }
        } else if let photo = record.samplePhoto {
          Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: 184)
            .overlay {
              Image(photo.assetName)
                .resizable()
                .scaledToFill()
            }
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusMd))
        }

        if let duration = record.voiceDuration {
          HStack(spacing: Tokens.spacingSm) {
            Image(systemName: "waveform")
              .foregroundStyle(Tokens.colorBorderBrand)
            Text("음성 기록")
              .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
              .foregroundStyle(Tokens.colorTextPrimary)
            Spacer()
            Text(duration)
              .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
              .foregroundStyle(Tokens.colorTextSecondary)
          }
          .padding(.horizontal, Tokens.spacingCompact)
          .padding(.vertical, Tokens.spacingSm)
          .background(RoundedRectangle(cornerRadius: Tokens.radiusMd).fill(Tokens.colorSkyAlpha25))
        }

        if !record.bodyText.isEmpty {
          Text(record.bodyText)
            .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
            .foregroundStyle(Tokens.colorTextPrimary)
            .multilineTextAlignment(.leading)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
        }
      }
      .padding(Tokens.spacingMd)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        RoundedRectangle(cornerRadius: Tokens.radiusXl)
          .fill(Tokens.colorBgSurface)
      )
    }
    .buttonStyle(.plain)
  }

  private var emptyDayCard: some View {
    VStack(spacing: Tokens.spacingSm) {
      Text("12월 \(selectedDay)일의 기록이 아직 없어요")
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
        .foregroundStyle(Tokens.colorTextPrimary)
      Text("아래 연필 버튼을 눌러 오늘의 순간을 남겨보세요")
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
        .foregroundStyle(Tokens.colorTextSecondary)
    }
    .padding(.vertical, Tokens.spacingXl)
    .padding(.horizontal, Tokens.spacingMd)
    .frame(maxWidth: .infinity)
    .background(
      RoundedRectangle(cornerRadius: Tokens.radiusXl)
        .fill(Tokens.colorBgSurface)
    )
  }
}
