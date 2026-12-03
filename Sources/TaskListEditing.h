#import <Foundation/Foundation.h>
#import "LiveFormatting.h"

NS_ASSUME_NONNULL_BEGIN

// Returns a replacement for the adjacent task siblings, including their children.
NSAttributedString * _Nullable NPTaskListByToggling(NSAttributedString *document,
                                                   NPBlockStyle trailingBlock,
                                                   NSUInteger trailingListLevel,
                                                   NSRange selection,
                                                   NSUInteger targetParagraphLocation,
                                                   BOOL sortCompletedTasks,
                                                   NSRange *replacementRange,
                                                   NSRange *newSelection,
                                                   NPBlockStyle *newTrailingBlock,
                                                   NSUInteger *newTrailingListLevel);

// Adds an unchecked sibling if continuing the target task would put it below completed tasks.
NSAttributedString * _Nullable NPTaskListByInsertingUnchecked(NSAttributedString *document,
                                                             NPBlockStyle trailingBlock,
                                                             NSUInteger trailingListLevel,
                                                             NSUInteger targetParagraphLocation,
                                                             NSRange *replacementRange,
                                                             NSRange *newSelection,
                                                             NPBlockStyle *newTrailingBlock,
                                                             NSUInteger *newTrailingListLevel);

NS_ASSUME_NONNULL_END
