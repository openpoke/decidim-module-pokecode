# frozen_string_literal: true

require "spec_helper"

describe Decidim::OpenDataExporter do
  let(:path) { Rails.root.join("tmp/open-data-#{SecureRandom.uuid}").to_s }
  let(:organization) { create(:organization) }
  let(:participatory_space) { create(:participatory_process, organization:, description: { "en" => mention }) }
  let(:author) { create(:user, :confirmed, organization:, name: "Rosa Parks", nickname: "rosa_parks") }
  let(:liker) { create(:user, :confirmed, organization:, name: "Ada Lovelace", nickname: "ada_lovelace") }
  let!(:proposal) { create(:proposal, users: [author], body: "Hello @ada_lovelace", component: create(:proposal_component, participatory_space:)) }
  let(:mention) { "Hello #{liker.to_global_id}" }

  before { create(:like, resource: proposal, author: liker) }

  after { FileUtils.rm_f(path) }

  def parse(content)
    CSV.parse(content, headers: true, col_sep: Decidim.default_csv_col_sep)
  end

  context "when exporting a resource" do
    it "exports it without the personal data" do
      expect(proposal.body["en"]).to eq(mention)

      described_class.new(organization, path, "proposals").export
      rows = parse(File.read(path))

      expect(rows.map { |row| row.to_h.slice("id", "body/en", "likes/total_count") }).to eq(
        [{ "id" => proposal.id.to_s, "body/en" => "Hello [participant]", "likes/total_count" => "1" }]
      )
      expect(rows.headers.grep(%r{\Aauthor/|user_likes})).to be_empty
      expect(File.read(path)).not_to match(/Rosa Parks|rosa_parks|Ada Lovelace|ada_lovelace/)
    end
  end

  context "when exporting all the resources" do
    let(:files) { Zip::File.open(path) { |zip| zip.to_h { |entry| [entry.name[/open-data-(.+)\.csv/, 1], entry.get_input_stream.read.force_encoding("UTF-8")] } } }
    let(:survey) { create(:survey, component: create(:surveys_component, participatory_space:)) }
    let(:question) { create(:questionnaire_question, questionnaire: survey.questionnaire, survey_responses_published_at: Time.current) }
    let(:description) { { "en" => mention } }

    before do
      debate = create(:debate, author:, description:, component: create(:debates_component, participatory_space:))
      create(:meeting, :published, author:, description:, component: create(:meeting_component, participatory_space:))
      create(:post, author:, component: create(:post_component, participatory_space:))
      create(:project, description:, budget: create(:budget, component: create(:budgets_component, participatory_space:)))
      create(:result, description:, component: create(:accountability_component, participatory_space:))
      create(:response, questionnaire: survey.questionnaire, question:, user: author, ip_hash: "an-ip-hash")
      create(:initiative, organization:, author:)
      [proposal, debate].each { |commentable| create(:comment, commentable:, author:, body: "Hello @ada_lovelace") }

      described_class.new(organization, path).export
    end

    it "exports every resource without the personal data" do
      with_mentions = %w(proposals proposal_comments debates debate_comments meetings projects results participatory_processes)
      names = with_mentions + %w(posts published_survey_user_responses initiatives)

      expect(files.slice(*names).transform_values { |content| parse(content).size }).to eq(names.index_with(1))
      expect(files.slice(*with_mentions).values).to all(include("Hello [participant]"))
      expect(files.values.join).not_to match(%r{Rosa Parks|rosa_parks|Ada Lovelace|ada_lovelace|an-ip-hash|Decidim::User/})
    end
  end
end
