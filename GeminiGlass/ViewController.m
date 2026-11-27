#import "ViewController.h"

static NSString * const kGeminiKeyPref = @"gemini_api_key_saved";
static NSString * const kGeminiModelPref = @"gemini_model_saved";

@interface ViewController () <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *apiKeyField;
@property (nonatomic, strong) UITextField *modelField;
@property (nonatomic, strong) UITextField *promptField;
@property (nonatomic, strong) UITextView *outputView;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Gemini Lite";
    self.view.backgroundColor = [UIColor colorWithRed:0.11 green:0.12 blue:0.15 alpha:1.0];
    [self setupFlatUI];
    [self loadSavedConfig];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tap];
}

- (void)dismissKeyboard {
    [self.view endEditing:YES];
}

- (void)setupFlatUI {
    CGFloat pad = 12.0;
    CGFloat w = CGRectGetWidth(self.view.bounds);
    CGFloat topY = 14.0;

    self.apiKeyField = [self makeFlatFieldWithPlaceholder:@"Dán Gemini API Key..." secure:YES];
    self.apiKeyField.frame = CGRectMake(pad, topY, w - pad * 2, 38);
    self.apiKeyField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:self.apiKeyField];

    topY += 46;
    self.modelField = [self makeFlatFieldWithPlaceholder:@"Model (vd: gemini-2.5-flash)" secure:NO];
    self.modelField.frame = CGRectMake(pad, topY, w - pad * 2 - 84, 38);
    self.modelField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:self.modelField];

    UIButton *saveBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    saveBtn.frame = CGRectMake(w - pad - 76, topY, 76, 38);
    saveBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    saveBtn.backgroundColor = [UIColor colorWithRed:0.20 green:0.24 blue:0.32 alpha:1.0];
    [saveBtn setTitle:@"Lưu" forState:UIControlStateNormal];
    [saveBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    saveBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    saveBtn.layer.cornerRadius = 6.0;
    [saveBtn addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:saveBtn];

    topY += 46;
    self.promptField = [self makeFlatFieldWithPlaceholder:@"Nhập câu hỏi cho Gemini..." secure:NO];
    self.promptField.returnKeyType = UIReturnKeySend;
    self.promptField.delegate = self;
    self.promptField.frame = CGRectMake(pad, topY, w - pad * 2 - 84, 38);
    self.promptField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:self.promptField];

    self.sendButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.sendButton.frame = CGRectMake(w - pad - 76, topY, 76, 38);
    self.sendButton.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    self.sendButton.backgroundColor = [UIColor colorWithRed:0.18 green:0.48 blue:0.95 alpha:1.0];
    [self.sendButton setTitle:@"Gửi" forState:UIControlStateNormal];
    [self.sendButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.sendButton.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    self.sendButton.layer.cornerRadius = 6.0;
    [self.sendButton addTarget:self action:@selector(sendPrompt) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.sendButton];

    topY += 48;
    CGFloat h = CGRectGetHeight(self.view.bounds);
    CGFloat outHeight = MAX(140.0, h - topY - 78.0);

    self.outputView = [[UITextView alloc] initWithFrame:CGRectMake(pad, topY, w - pad * 2, outHeight)];
    self.outputView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.outputView.editable = NO;
    self.outputView.backgroundColor = [UIColor colorWithRed:0.15 green:0.16 blue:0.20 alpha:1.0];
    self.outputView.textColor = [UIColor colorWithRed:0.93 green:0.95 blue:0.98 alpha:1.0];
    self.outputView.font = [UIFont systemFontOfSize:14];
    self.outputView.layer.cornerRadius = 6.0;
    self.outputView.text = @"Sẵn sàng. Nhập API Key và bấm Gửi.";
    [self.view addSubview:self.outputView];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    self.spinner.center = self.outputView.center;
    self.spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];
}

- (UITextField *)makeFlatFieldWithPlaceholder:(NSString *)placeholder secure:(BOOL)secure {
    UITextField *tf = [[UITextField alloc] init];
    tf.backgroundColor = [UIColor colorWithRed:0.16 green:0.17 blue:0.21 alpha:1.0];
    tf.textColor = [UIColor whiteColor];
    tf.font = [UIFont systemFontOfSize:14];
    tf.secureTextEntry = secure;
    tf.autocorrectionType = UITextAutocorrectionTypeNo;
    tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
    tf.layer.cornerRadius = 6.0;
    tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 1)];
    tf.leftViewMode = UITextFieldViewModeAlways;
    tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder
                                                           attributes:@{NSForegroundColorAttributeName: [UIColor lightGrayColor]}];
    return tf;
}

- (void)loadSavedConfig {
    NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
    NSString *key = [defs stringForKey:kGeminiKeyPref];
    NSString *model = [defs stringForKey:kGeminiModelPref];
    if (key.length > 0) self.apiKeyField.text = key;
    self.modelField.text = (model.length > 0) ? model : @"gemini-2.5-flash";
}

- (void)saveConfig {
    [self dismissKeyboard];
    NSString *key = [self.apiKeyField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *model = [self.modelField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (model.length == 0) model = @"gemini-2.5-flash";

    NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
    [defs setObject:key forKey:kGeminiKeyPref];
    [defs setObject:model forKey:kGeminiModelPref];
    [defs synchronize];
    self.outputView.text = @"Đã lưu API Key và Model.";
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendPrompt];
    return YES;
}

- (void)sendPrompt {
    [self dismissKeyboard];
    NSString *apiKey = [self.apiKeyField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *model = [self.modelField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *prompt = [self.promptField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

    if (apiKey.length == 0) {
        self.outputView.text = @"Vui lòng nhập Gemini API Key trước.";
        return;
    }
    if (prompt.length == 0) {
        self.outputView.text = @"Vui lòng nhập nội dung cần hỏi.";
        return;
    }
    if (model.length == 0) model = @"gemini-2.5-flash";

    [self saveConfig];
    self.sendButton.enabled = NO;
    [self.spinner startAnimating];
    self.outputView.text = @"Đang gửi yêu cầu...";

    NSString *urlStr = [NSString stringWithFormat:@"https://generativelanguage.googleapis.com/v1beta/models/%@:generateContent?key=%@",
                        [model stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]],
                        [apiKey stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]]];
    NSURL *url = [NSURL URLWithString:urlStr];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:45.0];
    req.HTTPMethod = @"POST";
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];

    NSDictionary *bodyObj = @{
        @"contents": @[
            @{@"parts": @[@{@"text": prompt}]}
        ]
    };
    NSError *jsonErr = nil;
    req.HTTPBody = [NSJSONSerialization dataWithJSONObject:bodyObj options:0 error:&jsonErr];

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSString *displayText = @"";
        if (error) {
            displayText = [NSString stringWithFormat:@"Lỗi mạng: %@", error.localizedDescription];
        } else if (!data) {
            displayText = @"Không nhận được dữ liệu phản hồi.";
        } else {
            NSError *parseErr = nil;
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&parseErr];
            if ([json isKindOfClass:[NSDictionary class]] && json[@"error"]) {
                displayText = [NSString stringWithFormat:@"API lỗi: %@", json[@"error"][@"message"] ?: @"Không rõ"];
            } else if ([json isKindOfClass:[NSDictionary class]]) {
                NSArray *candidates = json[@"candidates"];
                NSDictionary *first = candidates.firstObject;
                NSArray *parts = first[@"content"][@"parts"];
                NSMutableString *out = [NSMutableString string];
                for (NSDictionary *p in parts) {
                    if ([p[@"text"] isKindOfClass:[NSString class]]) {
                        [out appendString:p[@"text"]];
                    }
                }
                displayText = out.length > 0 ? out : [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            } else {
                displayText = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"Phản hồi không hợp lệ.";
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            [self.spinner stopAnimating];
            self.sendButton.enabled = YES;
            self.outputView.text = displayText;
        });
    }];
    [task resume];
}

@end
