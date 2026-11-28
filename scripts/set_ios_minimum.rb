require 'xcodeproj'
require 'rubygems/version'

minimum = Gem::Version.new(ENV.fetch('IOS_MINIMUM_VERSION')).to_s
podfile = 'ios/App/Podfile'
platform_setting = /^platform\s+:ios\s*,\s*['"]\d+(?:\.\d+)*['"]/
podfile_contents = File.read(podfile)
abort('Expected one iOS platform setting in the generated Podfile') unless podfile_contents.scan(platform_setting).length == 1
podfile_contents.sub!(platform_setting, "platform :ios, '#{minimum}'")

# Podspecs can declare a lower minimum than the app. Update their generated Xcode
# settings after Capacitor's own hook, on every pod install (including cap sync).
capacitor_hook = /^[ \t]*assertDeploymentTarget\(installer\)[ \t]*$/
abort('Capacitor post_install hook missing from the generated Podfile') unless podfile_contents.match?(capacitor_hook)
pod_minimum_hook = <<~RUBY.lines.map { |line| "  #{line}" }.join.chomp
  # BEGIN Weatherglass pod deployment targets
  minimum = Gem::Version.new('#{minimum}')
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |configuration|
      settings = configuration.build_settings
      target_version = settings['IPHONEOS_DEPLOYMENT_TARGET']
      if !Gem::Version.correct?(target_version.to_s) || Gem::Version.new(target_version.to_s) < minimum
        settings['IPHONEOS_DEPLOYMENT_TARGET'] = minimum.to_s
      end
    end
  end
  # END Weatherglass pod deployment targets
RUBY
podfile_contents.sub!(/\n  # BEGIN Weatherglass pod deployment targets\n.*?\n  # END Weatherglass pod deployment targets/m, '')
podfile_contents.sub!(capacitor_hook) { |line| "#{line}\n#{pod_minimum_hook}" }
File.write(podfile, podfile_contents)

project = Xcodeproj::Project.open('ios/App/App.xcodeproj')
target = project.targets.find { |item| item.name == 'App' } or abort('No App target')
(project.build_configurations + target.build_configurations).each do |configuration|
  configuration.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = minimum
end
project.save
