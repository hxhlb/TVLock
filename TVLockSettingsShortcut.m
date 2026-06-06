#import "TVLockSettingsShortcut.h"
#import <math.h>
#import <objc/runtime.h>

#define TVL_BUNDLE @"com.wrp1002.tvlock"
#define TVL_NOTIFY CFSTR("com.wrp1002.tvlock/ReloadPrefs")

@interface TVLButtonWindow : UIWindow
@property (nonatomic, weak) UIView *interactiveView;
@end

@implementation TVLButtonWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
	UIView *target = self.interactiveView;
	if (!target || self.hidden || !self.userInteractionEnabled)
		return nil;
	CGPoint converted = [target convertPoint:point fromView:self];
	return [target hitTest:converted withEvent:event];
}
@end

@interface TVLMenuButton : UIButton
@property (nonatomic, copy) dispatch_block_t tapHandler;
- (void)snapToEdgeAnimated:(BOOL)animated;
@end

@implementation TVLMenuButton {
	CGPoint dragStartCenter;
	CGPoint dragStartPoint;
	BOOL dragging;
}

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (!self) return nil;
	self.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.72];
	self.layer.cornerRadius = CGRectGetWidth(frame) * 0.5;
	self.layer.borderWidth = 1.0;
	self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.35].CGColor;
	self.layer.shadowColor = [UIColor blackColor].CGColor;
	self.layer.shadowOpacity = 0.35;
	self.layer.shadowRadius = 8.0;
	self.layer.shadowOffset = CGSizeMake(0.0, 4.0);
	self.tintColor = [UIColor whiteColor];
	if (@available(iOS 13.0, *))
		[self setImage:[UIImage systemImageNamed:@"gearshape.fill"] forState:UIControlStateNormal];
	else
		[self setTitle:@"TV" forState:UIControlStateNormal];
	self.accessibilityLabel = @"TVLock Settings";
	[self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
	return self;
}

- (void)tapped {
	if (!dragging && self.tapHandler)
		self.tapHandler();
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	[super touchesBegan:touches withEvent:event];
	UITouch *touch = touches.anyObject;
	dragging = NO;
	dragStartCenter = self.center;
	dragStartPoint = [touch locationInView:self.window];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	[super touchesMoved:touches withEvent:event];
	CGPoint point = [touches.anyObject locationInView:self.window];
	CGFloat dx = point.x - dragStartPoint.x;
	CGFloat dy = point.y - dragStartPoint.y;
	if (!dragging && hypot(dx, dy) > 6.0)
		dragging = YES;
	if (dragging)
		self.center = CGPointMake(dragStartCenter.x + dx, dragStartCenter.y + dy);
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	[super touchesEnded:touches withEvent:event];
	if (dragging)
		[self snapToEdgeAnimated:YES];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	[super touchesCancelled:touches withEvent:event];
	if (dragging)
		[self snapToEdgeAnimated:YES];
}

- (void)snapToEdgeAnimated:(BOOL)animated {
	UIWindow *window = self.window;
	if (!window) return;
	UIEdgeInsets insets = window.safeAreaInsets;
	CGFloat half = CGRectGetWidth(self.bounds) * 0.5;
	CGFloat margin = 14.0;
	CGPoint target = self.center;
	target.x = target.x <= CGRectGetMidX(window.bounds)
		? insets.left + margin + half
		: CGRectGetWidth(window.bounds) - insets.right - margin - half;
	target.y = MAX(insets.top + margin + half,
		MIN(CGRectGetHeight(window.bounds) - insets.bottom - margin - half, target.y));
	void (^changes)(void) = ^{ self.center = target; };
	if (animated)
		[UIView animateWithDuration:0.22 animations:changes];
	else
		changes();
}
@end

static void TVLShowButton(void);

@interface TVLSettingsController : UITableViewController <UIAdaptivePresentationControllerDelegate>
@end

@implementation TVLSettingsController {
	NSUserDefaults *defaults;
	NSArray<NSArray<NSDictionary *> *> *sections;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"TVLock";
	self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
	self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
		initWithTitle:@"Reset" style:UIBarButtonItemStylePlain target:self action:@selector(reset)];
	defaults = [[NSUserDefaults alloc] initWithSuiteName:TVL_BUNDLE];
	sections = @[
		@[
			@{@"title": @"Enabled", @"key": @"kEnabled", @"type": @"switch", @"default": @YES},
			@{@"title": @"Disable in Low Power Mode", @"key": @"kLPM", @"type": @"switch", @"default": @NO},
			@{@"title": @"Glow Effect", @"key": @"kGlow", @"type": @"switch", @"default": @YES},
			@{@"title": @"Use Smooth Animation", @"key": @"kSmooth", @"type": @"switch", @"default": @NO},
			@{@"title": @"Rotate With Screen", @"key": @"kLandscape", @"type": @"switch", @"default": @NO},
		],
		@[
			@{@"title": @"Line Thickness", @"key": @"kLine", @"type": @"slider", @"default": @4, @"min": @1, @"max": @10, @"integer": @YES},
			@{@"title": @"Dot Size", @"key": @"kDot", @"type": @"slider", @"default": @3, @"min": @1, @"max": @10, @"integer": @YES},
		],
		@[
			@{@"title": @"Squish Animation Time", @"key": @"kAnim1", @"type": @"slider", @"default": @0.15, @"min": @0, @"max": @0.5},
			@{@"title": @"Pause Time", @"key": @"kPause1", @"type": @"slider", @"default": @0.05, @"min": @0, @"max": @0.5},
			@{@"title": @"Closing Animation", @"key": @"kAnim2", @"type": @"slider", @"default": @0.15, @"min": @0, @"max": @0.5},
			@{@"title": @"Dot Fade Time", @"key": @"kAnim3", @"type": @"slider", @"default": @0.4, @"min": @0, @"max": @0.5},
		],
	];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return sections[section].count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return @[@"Options", @"Shape", @"Timing"][section];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	NSDictionary *item = sections[indexPath.section][indexPath.row];
	UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
	cell.textLabel.text = item[@"title"];
	NSString *key = item[@"key"];
	NSNumber *stored = [defaults objectForKey:key] ?: item[@"default"];
	if ([item[@"type"] isEqualToString:@"switch"]) {
		UISwitch *toggle = [[UISwitch alloc] init];
		toggle.on = stored.boolValue;
		objc_setAssociatedObject(toggle, @selector(controlChanged:), item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
		[toggle addTarget:self action:@selector(controlChanged:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
	}
	else {
		UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 145, 30)];
		slider.minimumValue = [item[@"min"] floatValue];
		slider.maximumValue = [item[@"max"] floatValue];
		slider.value = stored.floatValue;
		objc_setAssociatedObject(slider, @selector(controlChanged:), item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
		[slider addTarget:self action:@selector(controlChanged:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = slider;
		cell.detailTextLabel.text = [self valueText:stored item:item];
	}
	return cell;
}

- (NSString *)valueText:(NSNumber *)value item:(NSDictionary *)item {
	return [item[@"integer"] boolValue]
		? [NSString stringWithFormat:@"%ld", (long)lrint(value.doubleValue)]
		: [NSString stringWithFormat:@"%.2f s", value.doubleValue];
}

- (void)controlChanged:(UIControl *)control {
	NSDictionary *item = objc_getAssociatedObject(control, @selector(controlChanged:));
	NSNumber *value = nil;
	if ([control isKindOfClass:[UISwitch class]])
		value = @(((UISwitch *)control).isOn);
	else {
		UISlider *slider = (UISlider *)control;
		value = [item[@"integer"] boolValue] ? @(lrint(slider.value)) : @(slider.value);
		if ([item[@"integer"] boolValue])
			slider.value = value.floatValue;
		UITableViewCell *cell = (UITableViewCell *)slider.superview;
		while (cell && ![cell isKindOfClass:[UITableViewCell class]])
			cell = (UITableViewCell *)cell.superview;
		cell.detailTextLabel.text = [self valueText:value item:item];
	}
	[defaults setObject:value forKey:item[@"key"]];
	[defaults synchronize];
	CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), TVL_NOTIFY, nil, nil, true);
}

- (void)reset {
	for (NSArray *section in sections)
		for (NSDictionary *item in section)
			[defaults removeObjectForKey:item[@"key"]];
	[defaults synchronize];
	CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), TVL_NOTIFY, nil, nil, true);
	[self.tableView reloadData];
}

- (void)close {
	[self dismissViewControllerAnimated:YES completion:^{
		TVLShowButton();
	}];
}

- (void)presentationControllerDidDismiss:(UIPresentationController *)presentationController {
	TVLShowButton();
}
@end

static TVLButtonWindow *buttonWindow;
static UIWindow *panelWindow;
static TVLMenuButton *menuButton;
static BOOL shortcutInstalled;

static UIWindowScene *TVLActiveScene(void) {
	if (@available(iOS 13.0, *)) {
		UIWindowScene *fallback = nil;
		for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
			if (![scene isKindOfClass:[UIWindowScene class]]) continue;
			if (!fallback) fallback = (UIWindowScene *)scene;
			if (scene.activationState == UISceneActivationStateForegroundActive)
				return (UIWindowScene *)scene;
		}
		return fallback;
	}
	return nil;
}

static UIWindow *TVLCreateWindow(CGFloat level) {
	UIWindow *window;
	if (@available(iOS 13.0, *)) {
		UIWindowScene *scene = TVLActiveScene();
		if (!scene) return nil;
		window = [[UIWindow alloc] initWithWindowScene:scene];
	}
	else
		window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
	window.backgroundColor = [UIColor clearColor];
	window.windowLevel = level;
	return window;
}

static TVLButtonWindow *TVLCreateButtonWindow(CGFloat level) {
	TVLButtonWindow *window;
	if (@available(iOS 13.0, *)) {
		UIWindowScene *scene = TVLActiveScene();
		if (!scene) return nil;
		window = [[TVLButtonWindow alloc] initWithWindowScene:scene];
	}
	else
		window = [[TVLButtonWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
	window.backgroundColor = [UIColor clearColor];
	window.windowLevel = level;
	return window;
}

static void TVLPresentSettings(void) {
	buttonWindow.hidden = YES;
	panelWindow = TVLCreateWindow(UIWindowLevelAlert + 600.0);
	if (!panelWindow) {
		TVLShowButton();
		return;
	}
	UIViewController *host = [UIViewController new];
	host.view.backgroundColor = [UIColor clearColor];
	panelWindow.rootViewController = host;
	[panelWindow makeKeyAndVisible];

	TVLSettingsController *settings = [[TVLSettingsController alloc] initWithStyle:UITableViewStyleGrouped];
	UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:settings];
	navigation.modalPresentationStyle = UIModalPresentationPageSheet;
	[host presentViewController:navigation animated:YES completion:nil];

	navigation.presentationController.delegate = settings;
}

static void TVLShowButton(void) {
	dispatch_async(dispatch_get_main_queue(), ^{
		UIWindowScene *scene = TVLActiveScene();
		if (@available(iOS 13.0, *)) {
			if (!scene) {
				dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)),
					dispatch_get_main_queue(), ^{
						TVLShowButton();
					});
				return;
			}
			if (buttonWindow && buttonWindow.windowScene != scene) {
				buttonWindow.hidden = YES;
				buttonWindow = nil;
			}
		}
		if (panelWindow) {
			panelWindow.hidden = YES;
			panelWindow.rootViewController = nil;
			panelWindow = nil;
		}
		if (!buttonWindow) {
			buttonWindow = TVLCreateButtonWindow(UIWindowLevelAlert + 500.0);
			if (!buttonWindow) return;
			if (!menuButton) {
				menuButton = [[TVLMenuButton alloc] initWithFrame:CGRectMake(0, 0, 52, 52)];
				menuButton.tapHandler = ^{ TVLPresentSettings(); };
			}
			[buttonWindow addSubview:menuButton];
			buttonWindow.interactiveView = menuButton;
		}
		UIEdgeInsets insets = buttonWindow.safeAreaInsets;
		menuButton.frame = CGRectMake(CGRectGetWidth(buttonWindow.bounds) - insets.right - 70.0,
			insets.top + 110.0, 52.0, 52.0);
		[menuButton snapToEdgeAnimated:NO];
		buttonWindow.hidden = NO;
		buttonWindow.userInteractionEnabled = YES;
		[buttonWindow makeKeyAndVisible];
		[buttonWindow resignKeyWindow];
	});
}

@implementation TVLockSettingsShortcut
+ (void)install {
	if (!shortcutInstalled) {
		shortcutInstalled = YES;
		NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
		[center addObserverForName:UISceneDidActivateNotification object:nil
			queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
				TVLShowButton();
			}];
		[center addObserverForName:UIApplicationDidBecomeActiveNotification object:nil
			queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
				TVLShowButton();
			}];
	}
	TVLShowButton();
}
@end
