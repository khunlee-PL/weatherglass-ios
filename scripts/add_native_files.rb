require 'xcodeproj'

project = Xcodeproj::Project.open('ios/App/App.xcodeproj')
target = project.targets.find { |item| item.name == 'App' } or abort('no App target')
app_group = project.main_group.find_subpath('App', false) or abort('no App group')

{
  'PrivacyInfo.xcprivacy' => target.resources_build_phase,
  'SceneDelegate.swift' => target.source_build_phase
}.each do |name, phase|
  abort("#{name} missing from the App directory") unless File.file?("ios/App/App/#{name}")
  reference = app_group.files.find { |file| file.path == name } || app_group.new_reference(name)
  phase.add_file_reference(reference) unless phase.files.any? { |file| file.file_ref == reference }
end

project.save
