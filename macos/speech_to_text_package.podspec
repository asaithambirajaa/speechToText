Pod::Spec.new do |s|
  s.name             = 'speech_to_text_package'
  s.version          = '0.0.1'
  s.summary          = 'Flutter speech to text plugin'
  s.description      = 'A Flutter plugin for speech recognition using native macOS APIs.'
  s.homepage         = 'https://github.com/example/speech_to_text_package'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Author' => 'author@example.com' }
  s.source           = { :http => 'https://github.com/example/speech_to_text_package' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'
  s.platform         = :osx, '10.15'
  s.swift_version    = '5.0'
  s.frameworks       = ['Speech', 'AVFoundation']
end
