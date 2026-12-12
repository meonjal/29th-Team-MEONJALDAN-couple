import DesignSystem
import SwiftUI

public struct HomeView: View {
  @State private var viewModel: HomeViewModel

  public init(viewModel: HomeViewModel = HomeViewModel()) {
    _viewModel = State(initialValue: viewModel)
  }

  public var body: some View {
    VStack(spacing: Tokens.spacingLg) {
      Text("Couple")
        .font(.system(size: Tokens.fontSizeTitle, weight: .bold))
        .foregroundStyle(Tokens.colorTextPrimary)
      Text(statusText)
        .font(.system(size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextSecondary)
      CoupleButton("다시 확인") {
        Task { await viewModel.load() }
      }
    }
    .padding(Tokens.spacingLg)
    .task { await viewModel.load() }
  }

  private var statusText: String {
    switch viewModel.state {
    case .idle, .loading: "서버 확인 중"
    case .loaded(let status): "서버 상태: \(status)"
    case .failed: "서버에 연결할 수 없습니다"
    }
  }
}
