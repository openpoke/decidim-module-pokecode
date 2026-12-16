# frozen_string_literal: true

require "spec_helper"

# We make sure that the checksum of the file overriden is the same
# as the expected. If this test fails, it means that the overriden
# file should be updated to match any change/bug fix introduced in the core
checksums = [
  {
    package: "decidim-core",
    files: {
      "/app/models/decidim/notification.rb" => "4510aadea1546d3590a768eddf8a172c", # TODO: remove when fixed upstream
      "/lib/tasks/decidim_tasks.rake" => "c9e470d5857eae31fd477e668e0a6f9d",
      "/app/views/layouts/decidim/mailer.html.erb" => "6a08103c75e5db737a38cd365428a177",
      "/app/views/layouts/decidim/newsletter_base.html.erb" => "28111c73d348ec8d1cdc1180d3ff5d21",
      "/app/cells/decidim/content_blocks/html_cell.rb" => "67df12cd1caefa3a8ddb7d340dcd057f",
      "/app/packs/src/decidim/sw/sw.js" => "f740a793097d66cde35ef0000ace6cc7",
      "/app/controllers/decidim/open_data_controller.rb" => "01eb1081ea9ea700626d18faf919084a",
      "/app/controllers/decidim/offline_controller.rb" => "abec5e3a616542bbda53860cd63bbcbb",
      "/app/serializers/decidim/exporters/serializer.rb" => "e8cdaba83469fa78ae0adfef7a7afa0e",
      "/app/services/decidim/open_data_exporter.rb" => "231a2009ebed95bdfbf3e6d44dfe5e94"
    }
  },
  {
    package: "decidim-admin",
    files: {
      "/app/views/decidim/admin/dashboard/show.html.erb" => "d3cdc308ae81042c6c2b0e68b71be444"
    }
  },
  {
    package: "decidim-api",
    files: {
      "/lib/decidim/api/query_type.rb" => "cc1f3e4f4f79624e8581af49cbc18e43"
    }
  },
  {
    package: "decidim-proposals",
    files: {
      "/lib/decidim/proposals/proposal_serializer.rb" => "eadfc45fe2e1388d579a7ffa2f87c478"
    }
  },
  {
    package: "decidim-comments",
    files: {
      "/lib/decidim/comments/comment_serializer.rb" => "d76172e223ec6c41e598603a8e5212b1"
    }
  },
  {
    package: "decidim-debates",
    files: {
      "/lib/decidim/debates/debate_serializer.rb" => "f158d71a978b5b024de3960cb559cf4f"
    }
  },
  {
    package: "decidim-meetings",
    files: {
      "/lib/decidim/meetings/meeting_serializer.rb" => "1d0cf1c2251ddf54cdb78b50c34da0cf"
    }
  },
  {
    package: "decidim-blogs",
    files: {
      "/lib/decidim/blogs/post_serializer.rb" => "6c71996f161cefe4d2dbb07f90048b55"
    }
  },
  {
    package: "decidim-surveys",
    files: {
      "/lib/decidim/surveys/user_responses_serializer.rb" => "d0ea61ba56ee6177023c95004732b175"
    }
  },
  {
    package: "decidim-initiatives",
    files: {
      "/app/serializers/decidim/initiatives/open_data_initiative_serializer.rb" => "5e213e9ad04444b4ed9495be7fdcdfc9"
    }
  },
  {
    package: "aws-sdk-s3",
    files: {
      "/lib/aws-sdk-s3/customizations/object.rb" => "6028eb1988609943ac71797f63798fb6"
    }
  }
]

describe "Overriden files", type: :view do
  checksums.each do |item|
    spec = Gem::Specification.find_by_name(item[:package]) # rubocop:disable RSpec/LeakyLocalVariable
    item[:files].each do |file, signature|
      it "#{spec.gem_dir}#{file} matches checksum" do
        expect(md5("#{spec.gem_dir}#{file}")).to eq(signature)
      end
    end
  end

  private

  def md5(file)
    Digest::MD5.hexdigest(File.read(file))
  end
end
