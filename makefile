TARGET := iphoneos:clang:latest:10.0
ARCHS = arm64 armv7 armv7s

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = GeminiGlass
GeminiGlass_FILES = GeminiGlass/main.m GeminiGlass/AppDelegate.m GeminiGlass/ViewController.m
GeminiGlass_FRAMEWORKS = UIKit Foundation
GeminiGlass_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/application.mk
