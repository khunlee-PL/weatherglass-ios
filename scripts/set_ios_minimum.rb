require 'xcodeproj'

minimum = ENV.fetch('IOS_MINIMUM_VERSION')
podfile = 'ios/App/Podfile'
platform_setting = /^platform\s+:ios\s*,\s*['"]\d+(?:\.\d+)*['"]/
podfile_contents = File.read(podfile)
abort('Expected one iOS platform setting in the generated Podfile') unless podfile_contents.scan(platform_setting).length == 1
File.write(podfile, podfile_contents.sub(platform_setting, "platform :ios, '#{minimum}'"))

project = Xcodeproj::Project.open('ios/App/App.xcodeproj')
target = project.targets.find { |item| item.name == 'App' } or abort('No App target')
(project.build_configurations + target.build_configurations).each do |configuration|
  configuration.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = minimum
end
project.save
