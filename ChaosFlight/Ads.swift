import Foundation

// MARK: - 广告位预留(占位, 未接真实 SDK)
//
// 现在只是占位: 没有广告账号/App ID, 不引入第三方 SDK, 不需要 ATT 跟踪弹窗。
// 以后接入 AdMob / 穿山甲等时:
//   1. 在 AdConfig 填真实广告位 ID, 打开对应开关
//   2. 写一个遵循 AdManager 协议的真实实现(加载/展示激励视频与插屏)
//   3. 把 AdService.shared.manager 换成真实实现, UI 层不用改

enum AdConfig {
    /// 横幅广告位开关(菜单页/结算页底部)
    static let bannerEnabled = true
    /// 激励视频开关(结算翻倍 / 失败复活)
    static let rewardedEnabled = true
    /// 插屏开关(默认关闭, 避免打扰; 打开后每 N 局回菜单触发)
    static let interstitialEnabled = false
    static let interstitialEveryNGames = 3
    /// 广告位 ID 占位符(明显假值, 接入时替换为真实 ID)
    static let bannerAdUnitID = "ca-app-pub-XXXX/banner"
    static let rewardedAdUnitID = "ca-app-pub-XXXX/rewarded"
    static let interstitialAdUnitID = "ca-app-pub-XXXX/interstitial"
}

/// 广告管理器协议: 以后接 SDK 时实现这个协议即可
protocol AdManager {
    /// 展示激励视频; completion(true) 表示看完应发奖励
    func showRewarded(completion: @escaping (Bool) -> Void)
    /// 展示插屏(占位实现什么都不做)
    func showInterstitialIfNeeded(gamesFinished: Int)
}

/// 占位实现: 模拟倒计时后发奖励, 不假装是真广告(UI 会明说占位模拟)
final class PlaceholderAdManager: AdManager {
    func showRewarded(completion: @escaping (Bool) -> Void) {
        // UI 层负责展示占位倒计时, 这里只在倒计时结束后被调用发奖
        completion(true)
    }
    func showInterstitialIfNeeded(gamesFinished: Int) {
        guard AdConfig.interstitialEnabled else { return }
        guard gamesFinished > 0, gamesFinished % AdConfig.interstitialEveryNGames == 0 else { return }
        // TODO: 接入 SDK 后在此展示插屏广告 (AdConfig.interstitialAdUnitID)
    }
}

enum AdService {
    static var manager: AdManager = PlaceholderAdManager()
}
