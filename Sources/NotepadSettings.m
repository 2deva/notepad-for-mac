#import "NotepadSettings.h"
#import "EditorTypography.h"

NSString *const NPThemeDefaultsKey = @"NotepadTheme";
NSString *const NPTextSizeDefaultsKey = @"NotepadTextSize";
NSString *const NPFontDefaultsKey = @"NotepadFont";
NSString *const NPMarkdownDefaultsKey = @"NotepadMarkdown";
NSString *const NPCheckboxesDefaultsKey = @"NotepadCheckboxes";
NSString *const NPSortCompletedDefaultsKey = @"NotepadSortCompleted";
NSString *const NPRestoreTabsDefaultsKey = @"NotepadRestoreTabs";
NSString *const NPAlwaysShowTabsDefaultsKey = @"NotepadAlwaysShowTabs";
NSString *const NPSpellCheckDefaultsKey = @"NotepadSpellCheck";

void NPRegisterSettingsDefaults(NSUserDefaults *defaults) {
    [defaults registerDefaults:@{
        NPThemeDefaultsKey: @(NPThemeSystem),
        NPTextSizeDefaultsKey: @(NPDefaultEditorTextSize()),
        NPFontDefaultsKey: @(NPFontSystem),
        NPMarkdownDefaultsKey: @NO,
        NPCheckboxesDefaultsKey: @NO,
        NPSortCompletedDefaultsKey: @NO,
        NPRestoreTabsDefaultsKey: @NO,
        NPAlwaysShowTabsDefaultsKey: @NO,
        NPSpellCheckDefaultsKey: @NO,
    }];
}

static NSStackView *SettingsSection(NSString *title, NSArray<NSView *> *controls) {
    NSTextField *heading = [NSTextField labelWithString:title];
    heading.font = [NSFont boldSystemFontOfSize:NSFont.systemFontSize];

    NSStackView *section = [NSStackView stackViewWithViews:[@[heading] arrayByAddingObjectsFromArray:controls]];
    section.orientation = NSUserInterfaceLayoutOrientationVertical;
    section.alignment = NSLayoutAttributeLeading;
    section.spacing = 8;
    return section;
}

@interface NPSettingsWindowController ()
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, copy) void (^settingsChanged)(void);
@property (nonatomic, copy) void (^wordWrapChanged)(BOOL);
@property (nonatomic, strong) NSArray<NSButton *> *featureButtons;
@property (nonatomic, strong) NSButton *sortCompletedButton;
@property (nonatomic, strong) NSButton *wrapButton;
@property (nonatomic, strong) NSButton *automaticUpdateChecksButton;
@property (nonatomic, strong) NSPopUpButton *themePopup;
@property (nonatomic, strong) NSPopUpButton *fontPopup;
@property (nonatomic, strong) NSTextField *textSizeLabel;
@property (nonatomic, strong) NSStepper *textSizeStepper;
@end

@implementation NPSettingsWindowController

- (instancetype)initWithDefaults:(NSUserDefaults *)defaults
                 settingsChanged:(void (^)(void))settingsChanged
                 wordWrapChanged:(void (^)(BOOL))wordWrapChanged {
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 430, 360)
                                                  styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                    backing:NSBackingStoreBuffered defer:NO];
    self = [super initWithWindow:window];
    if (self) {
        _defaults = defaults;
        _settingsChanged = [settingsChanged copy];
        _wordWrapChanged = [wordWrapChanged copy];
        window.title = @"Notepad Settings";
        window.excludedFromWindowsMenu = YES;
        window.releasedWhenClosed = NO;
        [self buildControls];
        [self refreshWithWordWrap:NO];
        [window center];
    }
    return self;
}

- (NSButton *)buttonWithTitle:(NSString *)title key:(NSString *)key {
    NSButton *button = [NSButton checkboxWithTitle:title target:self action:@selector(changeFeature:)];
    button.identifier = key;
    return button;
}

- (void)buildControls {
    NSButton *markdown = [self buttonWithTitle:@"Markdown formatting" key:NPMarkdownDefaultsKey];
    NSButton *checkboxes = [self buttonWithTitle:@"Checkboxes" key:NPCheckboxesDefaultsKey];
    self.sortCompletedButton = [self buttonWithTitle:@"Move completed checkboxes to the bottom"
                                                 key:NPSortCompletedDefaultsKey];
    NSStackView *sortRow = [NSStackView stackViewWithViews:@[self.sortCompletedButton]];
    sortRow.edgeInsets = NSEdgeInsetsMake(0, 20, 0, 0);
    self.wrapButton = [NSButton checkboxWithTitle:@"Wrap long lines" target:self action:@selector(changeWrap:)];
    NSButton *spellCheck = [self buttonWithTitle:@"Check spelling as you type" key:NPSpellCheckDefaultsKey];

    NSButton *restore = [self buttonWithTitle:@"Restore tabs and drafts on launch" key:NPRestoreTabsDefaultsKey];
    restore.toolTip = @"Saved drafts can still be recovered from the File menu.";
    NSButton *showTabs = [self buttonWithTitle:@"Always show the tab bar" key:NPAlwaysShowTabsDefaultsKey];
    showTabs.toolTip = @"The tab bar still appears when more than one tab is open.";
    self.featureButtons = @[markdown, checkboxes, self.sortCompletedButton, spellCheck, restore, showTabs];

    self.automaticUpdateChecksButton = [NSButton checkboxWithTitle:@"Automatically check for updates"
                                                            target:nil action:nil];

    NSStackView *stack = [NSStackView stackViewWithViews:@[
        SettingsSection(@"Editing", @[markdown, checkboxes, sortRow, self.wrapButton, spellCheck]),
        SettingsSection(@"Tabs & Drafts", @[restore, showTabs]),
        SettingsSection(@"Appearance", @[[self appearanceControls]]),
        SettingsSection(@"Updates", @[self.automaticUpdateChecksButton]),
    ]];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 20;
    stack.translatesAutoresizingMaskIntoConstraints = NO;

    NSView *content = self.window.contentView;
    [content addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:22],
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:24],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-24],
    ]];
    [self.window setContentSize:NSMakeSize(430, stack.fittingSize.height + 44)];
}

- (NSGridView *)appearanceControls {
    self.themePopup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    [self.themePopup addItemsWithTitles:@[@"System", @"Light", @"Dark", @"Paper"]];
    self.themePopup.target = self;
    self.themePopup.action = @selector(changeTheme:);
    self.themePopup.accessibilityLabel = @"Theme";

    self.fontPopup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    [self.fontPopup addItemsWithTitles:@[@"System", @"Monospaced", @"Comic Sans MS"]];
    self.fontPopup.itemArray[0].tag = NPFontSystem;
    self.fontPopup.itemArray[1].tag = NPFontMonospaced;
    self.fontPopup.itemArray[2].tag = NPFontComicSans;
    self.fontPopup.autoenablesItems = NO;
    self.fontPopup.target = self;
    self.fontPopup.action = @selector(changeFont:);
    self.fontPopup.accessibilityLabel = @"Font";

    self.textSizeLabel = [NSTextField labelWithString:@""];
    self.textSizeLabel.alignment = NSTextAlignmentRight;
    self.textSizeStepper = [[NSStepper alloc] initWithFrame:NSZeroRect];
    self.textSizeStepper.minValue = NPConstrainEditorTextSize(1);
    self.textSizeStepper.maxValue = NPConstrainEditorTextSize(100);
    self.textSizeStepper.increment = 1;
    self.textSizeStepper.valueWraps = NO;
    self.textSizeStepper.target = self;
    self.textSizeStepper.action = @selector(changeTextSize:);
    self.textSizeStepper.accessibilityLabel = @"Text Size";

    NSStackView *textSize = [NSStackView stackViewWithViews:@[self.textSizeLabel, self.textSizeStepper]];
    textSize.alignment = NSLayoutAttributeCenterY;
    textSize.spacing = 6;
    [self.textSizeLabel.widthAnchor constraintGreaterThanOrEqualToConstant:42].active = YES;

    NSGridView *grid = [NSGridView gridViewWithViews:@[
        @[[NSTextField labelWithString:@"Theme"], self.themePopup],
        @[[NSTextField labelWithString:@"Font"], self.fontPopup],
        @[[NSTextField labelWithString:@"Text size"], textSize],
    ]];
    grid.columnSpacing = 12;
    grid.rowSpacing = 8;
    [grid columnAtIndex:0].xPlacement = NSGridCellPlacementTrailing;
    [grid columnAtIndex:1].xPlacement = NSGridCellPlacementLeading;
    return grid;
}

- (void)bindAutomaticUpdateChecksToUpdater:(SPUUpdater *)updater {
    [self.automaticUpdateChecksButton bind:NSValueBinding toObject:updater
                              withKeyPath:@"automaticallyChecksForUpdates" options:nil];
}

- (void)refreshWithWordWrap:(BOOL)wordWrap {
    for (NSButton *button in self.featureButtons) {
        button.state = [self.defaults boolForKey:button.identifier] ? NSControlStateValueOn : NSControlStateValueOff;
    }
    self.sortCompletedButton.enabled = [self.defaults boolForKey:NPCheckboxesDefaultsKey];
    self.wrapButton.state = wordWrap ? NSControlStateValueOn : NSControlStateValueOff;

    NSInteger theme = [self.defaults integerForKey:NPThemeDefaultsKey];
    NSInteger themeIndex = theme >= NPThemeSystem && theme <= NPThemePaper ? theme : NPThemeSystem;
    [self.themePopup selectItemAtIndex:themeIndex];

    NSInteger font = [self.defaults integerForKey:NPFontDefaultsKey];
    NSMenuItem *comicSans = [self.fontPopup.menu itemWithTag:NPFontComicSans];
    comicSans.enabled = NPComicSansFontName() != nil;
    if (![self.fontPopup.menu itemWithTag:font].enabled) font = NPFontSystem;
    [self.fontPopup selectItemWithTag:font];

    [self displayTextSize:NPConstrainEditorTextSize([self.defaults doubleForKey:NPTextSizeDefaultsKey])];
}

- (void)displayTextSize:(CGFloat)size {
    self.textSizeStepper.doubleValue = size;
    self.textSizeLabel.stringValue = [NSString stringWithFormat:@"%@ pt",
        [NSNumberFormatter localizedStringFromNumber:@(size) numberStyle:NSNumberFormatterDecimalStyle]];
}

- (void)changeFeature:(NSButton *)sender {
    [self.defaults setBool:sender.state == NSControlStateValueOn forKey:sender.identifier];
    self.sortCompletedButton.enabled = [self.defaults boolForKey:NPCheckboxesDefaultsKey];
    self.settingsChanged();
}

- (void)changeWrap:(NSButton *)sender {
    self.wordWrapChanged(sender.state == NSControlStateValueOn);
}

- (void)changeTheme:(NSPopUpButton *)sender {
    [self.defaults setInteger:sender.indexOfSelectedItem forKey:NPThemeDefaultsKey];
    self.settingsChanged();
}

- (void)changeFont:(NSPopUpButton *)sender {
    [self.defaults setInteger:sender.selectedItem.tag forKey:NPFontDefaultsKey];
    self.settingsChanged();
}

- (void)changeTextSize:(NSStepper *)sender {
    CGFloat size = NPConstrainEditorTextSize(sender.doubleValue);
    [self.defaults setDouble:size forKey:NPTextSizeDefaultsKey];
    [self displayTextSize:size];
    self.settingsChanged();
}

@end
