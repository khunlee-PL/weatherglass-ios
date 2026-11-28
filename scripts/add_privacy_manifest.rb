require 'xcodeproj'

project = Xcodeproj::Project.open('ios/App/App.xcodeproj')
target = project.targets.find { |item| item.name == 'App' } or abort('no App target')
app_group = project.main_group.find_subpath('App', false) or abort('no App group')

name = 'PrivacyInfo.xcprivacy'
abort("#{name} missing from the App directory") unless File.file?("ios/App/App/#{name}")
reference = app_group.files.find { |file| file.path == name } || app_group.new_reference(name)
resources = target.resources_build_phase
resources.add_file_reference(reference) unless resources.files.any? { |file| file.file_ref == reference }

project.save
