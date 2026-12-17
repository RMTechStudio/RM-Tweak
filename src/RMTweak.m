// RMTweak — skeleton dylib (v0.1.0)
//
// Host-agnostic proof of concept:
//   * loads via constructor, no Substrate / Logos dependency
//   * floating "RM" button (draggable, snaps to edge, position persisted)
//   * settings page with toggles persisted in the host app's NSUserDefaults
//
// No host-app-specific hooks yet. Feature toggles are placeholders so the
// load -> UI -> persistence chain can be verified before real features land.

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

static NSString *const kRMTweakVersion = @"0.1.0";

static NSString *const kKeyEnabled     = @"com.rmstudio.tweak.enabled";
static NSString *const kKeyFeatureA    = @"com.rmstudio.tweak.featureA";
static NSString *const kKeyFeatureB    = @"com.rmstudio.tweak.featureB";
static NSString *const kKeyFeatureC    = @"com.rmstudio.tweak.featureC";
static NSString *const kKeyTranslucent = @"com.rmstudio.tweak.translucentButton";
static NSString *const kKeyButtonX     = @"com.rmstudio.tweak.buttonX"; // normalized 0..1
static NSString *const kKeyButtonY     = @"com.rmstudio.tweak.buttonY"; // normalized 0..1

static void RMTweakRegisterDefaults(void) {
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{
        kKeyEnabled: @YES,
        kKeyFeatureA: @NO,
        kKeyFeatureB: @NO,
        kKeyFeatureC: @NO,
        kKeyTranslucent: @NO,
        kKeyButtonX: @0.88,
        kKeyButtonY: @0.72,
    }];
}

@class RMTweakManager;
@interface RMTweakManager : NSObject
+ (instancetype)shared;
- (void)start;
- (void)refreshButtonAppearance;
- (void)resetButtonPosition;
@end

// ---------------------------------------------------------------- settings UI

@interface RMTweakSettingsViewController : UITableViewController
@end

@implementation RMTweakSettingsViewController

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"RM Tweak";
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose
                                                      target:self
                                                      action:@selector(closeTapped)];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

// Sections: 0 master, 1 placeholder features, 2 appearance, 3 info, 4 reset
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 5;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case 0: return 1;
        case 1: return 3;
        case 2: return 1;
        case 3: return 3;
        default: return 1;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case 0: return @"總開關";
        case 1: return @"功能（預留）";
        case 2: return @"外觀";
        case 3: return @"資訊";
        default: return nil;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) {
        return @"關閉時所有功能停用，浮動按鈕保留，方便隨時回來開啟。";
    }
    if (section == 1) {
        return @"骨架版先驗證載入與設定保存，功能開關尚未接上實際功能。";
    }
    return nil;
}

- (NSString *)keyForIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) return kKeyEnabled;
    if (indexPath.section == 1) {
        switch (indexPath.row) {
            case 0: return kKeyFeatureA;
            case 1: return kKeyFeatureB;
            default: return kKeyFeatureC;
        }
    }
    if (indexPath.section == 2) return kKeyTranslucent;
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
         cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *const reuseID = @"RMTweakCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseID];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
                                      reuseIdentifier:reuseID];
    }
    cell.accessoryView = nil;
    cell.detailTextLabel.text = nil;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.textColor = [UIColor labelColor];

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

    if (indexPath.section == 3) {
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"Tweak 版本";
                cell.detailTextLabel.text = kRMTweakVersion;
                break;
            case 1:
                cell.textLabel.text = @"宿主 App";
                cell.detailTextLabel.text = [[NSBundle mainBundle] bundleIdentifier] ?: @"-";
                break;
            default:
                cell.textLabel.text = @"iOS 版本";
                cell.detailTextLabel.text = [UIDevice currentDevice].systemVersion;
                break;
        }
        return cell;
    }

    if (indexPath.section == 4) {
        cell.textLabel.text = @"重置所有設定";
        cell.textLabel.textColor = [UIColor systemRedColor];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        return cell;
    }

    NSArray<NSArray<NSString *> *> *titles = @[
        @[@"啟用 RM Tweak"],
        @[@"功能 A（預留）", @"功能 B（預留）", @"功能 C（預留）"],
        @[@"浮動按鈕半透明"],
    ];
    cell.textLabel.text = titles[indexPath.section][indexPath.row];
    cell.textLabel.textAlignment = NSTextAlignmentLeft;

    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.on = [defaults boolForKey:[self keyForIndexPath:indexPath]];
    toggle.tag = indexPath.section * 10 + indexPath.row;
    [toggle addTarget:self
               action:@selector(toggleChanged:)
     forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = toggle;
    return cell;
}

- (void)toggleChanged:(UISwitch *)sender {
    NSIndexPath *indexPath = [NSIndexPath indexPathForRow:sender.tag % 10
                                                inSection:sender.tag / 10];
    NSString *key = [self keyForIndexPath:indexPath];
    if (!key) return;
    [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:key];
    if ([key isEqualToString:kKeyTranslucent]) {
        [[RMTweakManager shared] refreshButtonAppearance];
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 4) return;

    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"重置所有設定？"
                                            message:@"開關與浮動按鈕位置都會回到預設值。"
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                              style:UIAlertActionStyleCancel
                                            handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"重置"
                                              style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction *action) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        for (NSString *key in @[kKeyEnabled, kKeyFeatureA, kKeyFeatureB,
                                kKeyFeatureC, kKeyTranslucent, kKeyButtonX, kKeyButtonY]) {
            [defaults removeObjectForKey:key];
        }
        [[RMTweakManager shared] refreshButtonAppearance];
        [[RMTweakManager shared] resetButtonPosition];
        [weakSelf.tableView reloadData];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

// ------------------------------------------------------------------- manager

@interface RMTweakManager ()
@property (nonatomic, strong) UIButton *button;
@property (nonatomic, weak) UIWindow *hostWindow;
@property (nonatomic, assign) NSInteger installAttempts;
@end

@implementation RMTweakManager

+ (instancetype)shared {
    static RMTweakManager *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[RMTweakManager alloc] init];
    });
    return instance;
}

- (void)start {
    RMTweakRegisterDefaults();
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(tryInstallButton)
                   name:UIApplicationDidFinishLaunchingNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(tryInstallButton)
                   name:UISceneDidActivateNotification
                 object:nil];
    // In case the dylib is loaded after launch (shouldn't happen with
    // LC_LOAD_DYLIB, but retrying is harmless).
    dispatch_async(dispatch_get_main_queue(), ^{
        [self tryInstallButton];
    });
}

- (UIWindow *)findKeyWindow {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        if (scene.activationState != UISceneActivationStateForegroundActive &&
            scene.activationState != UISceneActivationStateForegroundInactive) {
            continue;
        }
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        for (UIWindow *window in windowScene.windows) {
            if (window.isKeyWindow) return window;
        }
        if (windowScene.windows.count > 0) return windowScene.windows.firstObject;
    }
    return nil;
}

- (void)tryInstallButton {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self tryInstallButton]; });
        return;
    }

    UIWindow *window = [self findKeyWindow];
    if (!window) {
        if (self.installAttempts < 30) {
            self.installAttempts += 1;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [self tryInstallButton];
            });
        }
        return;
    }
    self.installAttempts = 0;

    if (self.button && self.button.superview == window) {
        [window bringSubviewToFront:self.button];
        return;
    }

    if (!self.button) {
        self.button = [self makeButton];
    }
    self.hostWindow = window;
    [window addSubview:self.button];
    [self resetButtonPosition];
    [self refreshButtonAppearance];
    NSLog(@"[RMTweak] floating button installed (v%@)", kRMTweakVersion);
}

- (UIButton *)makeButton {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(0, 0, 52, 52);
    button.layer.cornerRadius = 26;
    button.layer.borderWidth = 1.0;
    button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.35].CGColor;
    button.layer.shadowColor = [UIColor blackColor].CGColor;
    button.layer.shadowOpacity = 0.25;
    button.layer.shadowRadius = 6;
    button.layer.shadowOffset = CGSizeMake(0, 2);
    button.backgroundColor = [UIColor blackColor];
    [button setTitle:@"RM" forState:UIControlStateNormal];
    [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [button addTarget:self
               action:@selector(buttonTapped)
     forControlEvents:UIControlEventTouchUpInside];
    UIPanGestureRecognizer *pan =
        [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(buttonPanned:)];
    [button addGestureRecognizer:pan];
    return button;
}

- (void)refreshButtonAppearance {
    if (!self.button) return;
    BOOL translucent = [[NSUserDefaults standardUserDefaults] boolForKey:kKeyTranslucent];
    self.button.alpha = translucent ? 0.45 : 0.95;
}

- (void)resetButtonPosition {
    if (!self.button || !self.hostWindow) return;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    CGFloat nx = [defaults doubleForKey:kKeyButtonX];
    CGFloat ny = [defaults doubleForKey:kKeyButtonY];
    CGRect bounds = self.hostWindow.bounds;
    CGFloat half = 26;
    CGFloat x = MIN(MAX(nx * bounds.size.width, half + 8), bounds.size.width - half - 8);
    CGFloat y = MIN(MAX(ny * bounds.size.height, half + 60), bounds.size.height - half - 40);
    self.button.center = CGPointMake(x, y);
}

- (void)buttonPanned:(UIPanGestureRecognizer *)pan {
    UIView *view = pan.view;
    UIWindow *window = self.hostWindow;
    if (!view || !window) return;

    CGPoint translation = [pan translationInView:window];
    view.center = CGPointMake(view.center.x + translation.x,
                              view.center.y + translation.y);
    [pan setTranslation:CGPointZero inView:window];

    if (pan.state == UIGestureRecognizerStateEnded ||
        pan.state == UIGestureRecognizerStateCancelled) {
        CGRect bounds = window.bounds;
        CGFloat half = 26;
        // Snap to the nearest horizontal edge.
        CGFloat targetX = (view.center.x < bounds.size.width / 2)
            ? half + 8
            : bounds.size.width - half - 8;
        CGFloat targetY = MIN(MAX(view.center.y, half + 60),
                              bounds.size.height - half - 40);
        [UIView animateWithDuration:0.2 animations:^{
            view.center = CGPointMake(targetX, targetY);
        }];
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:targetX / bounds.size.width forKey:kKeyButtonX];
        [defaults setDouble:targetY / bounds.size.height forKey:kKeyButtonY];
    }
}

- (UIViewController *)topViewController {
    UIViewController *top = self.hostWindow.rootViewController;
    while (top.presentedViewController) {
        top = top.presentedViewController;
    }
    if ([top isKindOfClass:[UINavigationController class]]) {
        top = [(UINavigationController *)top visibleViewController] ?: top;
    }
    if ([top isKindOfClass:[UITabBarController class]]) {
        top = [(UITabBarController *)top selectedViewController] ?: top;
    }
    return top;
}

- (void)buttonTapped {
    UIViewController *top = [self topViewController];
    if (!top || [top isKindOfClass:[RMTweakSettingsViewController class]]) return;

    RMTweakSettingsViewController *settings = [[RMTweakSettingsViewController alloc] init];
    UINavigationController *nav =
        [[UINavigationController alloc] initWithRootViewController:settings];
    [top presentViewController:nav animated:YES completion:nil];
}

@end

// ---------------------------------------------------------------- entry point

__attribute__((constructor))
static void RMTweakInit(void) {
    NSLog(@"[RMTweak] loaded v%@ into %@",
          kRMTweakVersion, [[NSBundle mainBundle] bundleIdentifier]);
    [[RMTweakManager shared] start];
}
