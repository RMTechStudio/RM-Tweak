// RMTweak — local UI customization dylib (v0.2.0)
//
// Host-agnostic: no Substrate / Logos, no host-app private classes.
//   * floating "RM" button (draggable, snaps to edge, position persisted)
//   * settings page persisted in the host app's NSUserDefaults
//   * appearance override (system / light / dark)
//   * night filter overlay (dim slider, touch pass-through)
//   * button size / color / translucency / auto-fade
//   * keep screen awake
// Master switch off = everything reverts, button stays as the way back in.

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

static NSString *const kRMTweakVersion = @"0.2.0";

static NSString *const kKeyEnabled     = @"com.rmstudio.tweak.enabled";
static NSString *const kKeyAppearance  = @"com.rmstudio.tweak.appearance";   // 0 system, 1 light, 2 dark
static NSString *const kKeyNightFilter = @"com.rmstudio.tweak.nightFilter";  // 0.0 .. 0.6
static NSString *const kKeyKeepAwake   = @"com.rmstudio.tweak.keepAwake";
static NSString *const kKeyButtonSize  = @"com.rmstudio.tweak.buttonSize";   // 0 small, 1 medium, 2 large
static NSString *const kKeyButtonColor = @"com.rmstudio.tweak.buttonColor";  // 0 black, 1 white, 2 blue
static NSString *const kKeyTranslucent = @"com.rmstudio.tweak.translucentButton";
static NSString *const kKeyAutoFade    = @"com.rmstudio.tweak.autoFade";
static NSString *const kKeyButtonX     = @"com.rmstudio.tweak.buttonX"; // normalized 0..1
static NSString *const kKeyButtonY     = @"com.rmstudio.tweak.buttonY"; // normalized 0..1

static NSArray<NSString *> *RMTweakAllKeys(void) {
    return @[kKeyEnabled, kKeyAppearance, kKeyNightFilter, kKeyKeepAwake,
             kKeyButtonSize, kKeyButtonColor, kKeyTranslucent, kKeyAutoFade,
             kKeyButtonX, kKeyButtonY,
             // legacy skeleton keys, cleaned up on reset
             @"com.rmstudio.tweak.featureA",
             @"com.rmstudio.tweak.featureB",
             @"com.rmstudio.tweak.featureC"];
}

static void RMTweakRegisterDefaults(void) {
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{
        kKeyEnabled: @YES,
        kKeyAppearance: @0,
        kKeyNightFilter: @0.0,
        kKeyKeepAwake: @NO,
        kKeyButtonSize: @1,
        kKeyButtonColor: @0,
        kKeyTranslucent: @NO,
        kKeyAutoFade: @NO,
        kKeyButtonX: @0.88,
        kKeyButtonY: @0.72,
    }];
}

static BOOL RMTweakMasterEnabled(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kKeyEnabled];
}

@class RMTweakManager;
@interface RMTweakManager : NSObject
+ (instancetype)shared;
- (void)start;
- (void)applyAll;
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

// Sections: 0 master, 1 interface, 2 floating button, 3 info, 4 reset
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 5;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case 0: return 1;
        case 1: return 3;
        case 2: return 4;
        case 3: return 3;
        default: return 1;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case 0: return @"總開關";
        case 1: return @"介面自訂";
        case 2: return @"浮動按鈕";
        case 3: return @"資訊";
        default: return nil;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) {
        return @"關閉時所有自訂還原，浮動按鈕保留，方便隨時回來開啟。";
    }
    if (section == 1) {
        return @"外觀與夜間濾鏡即時生效；夜間濾鏡不影響觸控。";
    }
    return nil;
}

- (UISwitch *)makeSwitchForKey:(NSString *)key tag:(NSInteger)tag {
    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.on = [[NSUserDefaults standardUserDefaults] boolForKey:key];
    toggle.tag = tag;
    [toggle addTarget:self
               action:@selector(toggleChanged:)
     forControlEvents:UIControlEventValueChanged];
    return toggle;
}

- (UISegmentedControl *)makeSegmentedWithItems:(NSArray<NSString *> *)items
                                           key:(NSString *)key
                                           tag:(NSInteger)tag {
    UISegmentedControl *segmented =
        [[UISegmentedControl alloc] initWithItems:items];
    segmented.selectedSegmentIndex =
        [[NSUserDefaults standardUserDefaults] integerForKey:key];
    segmented.tag = tag;
    segmented.frame = CGRectMake(0, 0, 168, 32);
    [segmented addTarget:self
                  action:@selector(segmentedChanged:)
        forControlEvents:UIControlEventValueChanged];
    return segmented;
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
    cell.textLabel.textAlignment = NSTextAlignmentLeft;
    NSInteger tag = indexPath.section * 10 + indexPath.row;

    if (indexPath.section == 0) {
        cell.textLabel.text = @"啟用 RM Tweak";
        cell.accessoryView = [self makeSwitchForKey:kKeyEnabled tag:tag];
        return cell;
    }

    if (indexPath.section == 1) {
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"外觀模式";
                cell.accessoryView = [self makeSegmentedWithItems:@[@"系統", @"淺色", @"深色"]
                                                               key:kKeyAppearance
                                                               tag:tag];
                break;
            case 1: {
                cell.textLabel.text = @"夜間濾鏡";
                UISlider *slider = [[UISlider alloc] init];
                slider.frame = CGRectMake(0, 0, 168, 32);
                slider.minimumValue = 0.0;
                slider.maximumValue = 0.6;
                slider.value = [[NSUserDefaults standardUserDefaults]
                    floatForKey:kKeyNightFilter];
                slider.tag = tag;
                [slider addTarget:self
                           action:@selector(sliderChanged:)
                 forControlEvents:UIControlEventValueChanged];
                cell.accessoryView = slider;
                break;
            }
            default:
                cell.textLabel.text = @"保持螢幕常亮";
                cell.accessoryView = [self makeSwitchForKey:kKeyKeepAwake tag:tag];
                break;
        }
        return cell;
    }

    if (indexPath.section == 2) {
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"按鈕大小";
                cell.accessoryView = [self makeSegmentedWithItems:@[@"小", @"中", @"大"]
                                                               key:kKeyButtonSize
                                                               tag:tag];
                break;
            case 1:
                cell.textLabel.text = @"按鈕顏色";
                cell.accessoryView = [self makeSegmentedWithItems:@[@"黑", @"白", @"藍"]
                                                               key:kKeyButtonColor
                                                               tag:tag];
                break;
            case 2:
                cell.textLabel.text = @"浮動按鈕半透明";
                cell.accessoryView = [self makeSwitchForKey:kKeyTranslucent tag:tag];
                break;
            default:
                cell.textLabel.text = @"閒置自動淡出";
                cell.accessoryView = [self makeSwitchForKey:kKeyAutoFade tag:tag];
                break;
        }
        return cell;
    }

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

    cell.textLabel.text = @"重置所有設定";
    cell.textLabel.textColor = [UIColor systemRedColor];
    cell.textLabel.textAlignment = NSTextAlignmentCenter;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}

- (NSString *)switchKeyForTag:(NSInteger)tag {
    switch (tag) {
        case 0:  return kKeyEnabled;
        case 12: return kKeyKeepAwake;
        case 22: return kKeyTranslucent;
        case 23: return kKeyAutoFade;
        default: return nil;
    }
}

- (void)toggleChanged:(UISwitch *)sender {
    NSString *key = [self switchKeyForTag:sender.tag];
    if (!key) return;
    [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:key];
    [[RMTweakManager shared] applyAll];
}

- (void)segmentedChanged:(UISegmentedControl *)sender {
    NSString *key = nil;
    switch (sender.tag) {
        case 10: key = kKeyAppearance; break;
        case 20: key = kKeyButtonSize; break;
        case 21: key = kKeyButtonColor; break;
        default: break;
    }
    if (!key) return;
    [[NSUserDefaults standardUserDefaults]
        setInteger:sender.selectedSegmentIndex forKey:key];
    [[RMTweakManager shared] applyAll];
}

- (void)sliderChanged:(UISlider *)sender {
    [[NSUserDefaults standardUserDefaults] setFloat:sender.value
                                             forKey:kKeyNightFilter];
    [[RMTweakManager shared] applyAll];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 4) return;

    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"重置所有設定？"
                                            message:@"自訂項目與浮動按鈕位置都會回到預設值。"
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                              style:UIAlertActionStyleCancel
                                            handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"重置"
                                              style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction *action) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        for (NSString *key in RMTweakAllKeys()) {
            [defaults removeObjectForKey:key];
        }
        [[RMTweakManager shared] applyAll];
        [[RMTweakManager shared] resetButtonPosition];
        [weakSelf.tableView reloadData];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

// ------------------------------------------------------------------- manager

@interface RMTweakManager ()
@property (nonatomic, strong) UIButton *button;
@property (nonatomic, strong) UIView *overlay;
@property (nonatomic, weak) UIWindow *hostWindow;
@property (nonatomic, assign) NSInteger installAttempts;
@property (nonatomic, strong) NSTimer *fadeTimer;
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

    if (!self.button) {
        self.button = [self makeButton];
    }
    if (!self.overlay) {
        self.overlay = [[UIView alloc] init];
        self.overlay.backgroundColor = [UIColor blackColor];
        self.overlay.alpha = 0;
        self.overlay.userInteractionEnabled = NO;
        self.overlay.autoresizingMask =
            UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }

    self.hostWindow = window;
    if (self.overlay.superview != window) {
        self.overlay.frame = window.bounds;
        [window addSubview:self.overlay];
    }
    if (self.button.superview != window) {
        [window addSubview:self.button];
        [self resetButtonPosition];
    }
    [window bringSubviewToFront:self.overlay];
    [window bringSubviewToFront:self.button];
    [self applyAll];
}

- (UIButton *)makeButton {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.layer.borderWidth = 1.0;
    button.layer.borderColor = [UIColor colorWithWhite:0.5 alpha:0.35].CGColor;
    button.layer.shadowColor = [UIColor blackColor].CGColor;
    button.layer.shadowOpacity = 0.25;
    button.layer.shadowRadius = 6;
    button.layer.shadowOffset = CGSizeMake(0, 2);
    [button setTitle:@"RM" forState:UIControlStateNormal];
    [button addTarget:self
               action:@selector(buttonTapped)
     forControlEvents:UIControlEventTouchUpInside];
    UIPanGestureRecognizer *pan =
        [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(buttonPanned:)];
    [button addGestureRecognizer:pan];
    return button;
}

- (CGFloat)buttonDiameter {
    switch ([[NSUserDefaults standardUserDefaults] integerForKey:kKeyButtonSize]) {
        case 0: return 44;
        case 2: return 64;
        default: return 52;
    }
}

- (void)applyAll {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self applyAll]; });
        return;
    }
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    BOOL enabled = RMTweakMasterEnabled();

    // Appearance override
    if (self.hostWindow) {
        UIUserInterfaceStyle style = UIUserInterfaceStyleUnspecified;
        if (enabled) {
            switch ([defaults integerForKey:kKeyAppearance]) {
                case 1: style = UIUserInterfaceStyleLight; break;
                case 2: style = UIUserInterfaceStyleDark; break;
                default: break;
            }
        }
        self.hostWindow.overrideUserInterfaceStyle = style;
    }

    // Night filter overlay
    if (self.overlay) {
        CGFloat dim = enabled ? [defaults floatForKey:kKeyNightFilter] : 0;
        self.overlay.alpha = dim;
        self.overlay.hidden = dim <= 0.001;
    }

    // Keep screen awake
    [UIApplication sharedApplication].idleTimerDisabled =
        enabled && [defaults boolForKey:kKeyKeepAwake];

    // Button style
    if (self.button) {
        CGFloat diameter = [self buttonDiameter];
        CGPoint center = self.button.center;
        self.button.frame = CGRectMake(0, 0, diameter, diameter);
        self.button.center = center;
        self.button.layer.cornerRadius = diameter / 2;

        switch ([defaults integerForKey:kKeyButtonColor]) {
            case 1:
                self.button.backgroundColor = [UIColor whiteColor];
                [self.button setTitleColor:[UIColor blackColor]
                                  forState:UIControlStateNormal];
                break;
            case 2:
                self.button.backgroundColor = [UIColor systemBlueColor];
                [self.button setTitleColor:[UIColor whiteColor]
                                  forState:UIControlStateNormal];
                break;
            default:
                self.button.backgroundColor = [UIColor blackColor];
                [self.button setTitleColor:[UIColor whiteColor]
                                  forState:UIControlStateNormal];
                break;
        }
        self.button.titleLabel.font =
            [UIFont boldSystemFontOfSize:(diameter >= 64 ? 18 : (diameter <= 44 ? 13 : 15))];
        [self restoreButtonAlpha];
    }
}

- (void)restoreButtonAlpha {
    [self.fadeTimer invalidate];
    self.fadeTimer = nil;
    if (!self.button) return;
    BOOL translucent =
        [[NSUserDefaults standardUserDefaults] boolForKey:kKeyTranslucent];
    self.button.alpha = translucent ? 0.45 : 0.95;

    BOOL autoFade = RMTweakMasterEnabled() &&
        [[NSUserDefaults standardUserDefaults] boolForKey:kKeyAutoFade];
    if (autoFade) {
        __weak typeof(self) weakSelf = self;
        self.fadeTimer = [NSTimer scheduledTimerWithTimeInterval:3.0
                                                          repeats:NO
                                                            block:^(NSTimer *timer) {
            [UIView animateWithDuration:0.4 animations:^{
                weakSelf.button.alpha = 0.25;
            }];
        }];
    }
}

- (void)resetButtonPosition {
    if (!self.button || !self.hostWindow) return;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    CGFloat nx = [defaults doubleForKey:kKeyButtonX];
    CGFloat ny = [defaults doubleForKey:kKeyButtonY];
    CGRect bounds = self.hostWindow.bounds;
    CGFloat half = [self buttonDiameter] / 2;
    CGFloat x = MIN(MAX(nx * bounds.size.width, half + 8), bounds.size.width - half - 8);
    CGFloat y = MIN(MAX(ny * bounds.size.height, half + 60), bounds.size.height - half - 40);
    self.button.center = CGPointMake(x, y);
}

- (void)buttonPanned:(UIPanGestureRecognizer *)pan {
    UIView *view = pan.view;
    UIWindow *window = self.hostWindow;
    if (!view || !window) return;

    if (pan.state == UIGestureRecognizerStateBegan) {
        [self restoreButtonAlpha];
    }
    CGPoint translation = [pan translationInView:window];
    view.center = CGPointMake(view.center.x + translation.x,
                              view.center.y + translation.y);
    [pan setTranslation:CGPointZero inView:window];

    if (pan.state == UIGestureRecognizerStateEnded ||
        pan.state == UIGestureRecognizerStateCancelled) {
        CGRect bounds = window.bounds;
        CGFloat half = [self buttonDiameter] / 2;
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
        [self restoreButtonAlpha];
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
    [self restoreButtonAlpha];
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
