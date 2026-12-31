# frozen_string_literal: true

require "test_helper"

module Maintenance
  class RedrawServiceCoatsTaskTest < ActiveSupport::TestCase
    include ActiveJob::TestHelper

    GENERATOR = "#{Settings.service_coat_generator.base_url.internal}/"

    setup do
      @task = RedrawServiceCoatsTask.new
      @member = create(:user)
      create(:assignment, user: @member)
    end

    test "covers active members, including those who already have a coat" do
      draw_coats("first coat")
      GenerateServiceCoatJob.perform_now(@member)
      honorably_discharged_user

      assert_equal [@member], @task.collection.to_a
    end

    test "covers honorably discharged members when asked" do
      retired = honorably_discharged_user
      create(:discharge, user: create(:user), type: :general)
      create(:user) # never served

      @task.include_honorably_discharged = true

      assert_equal [@member, retired].sort_by(&:id), @task.collection.sort_by(&:id)
    end

    test "redraws every coat when run from the maintenance page" do
      draw_coats("new coat")
      retired = honorably_discharged_user

      perform_enqueued_jobs do
        MaintenanceTasks::Runner.run(name: "Maintenance::RedrawServiceCoatsTask",
          arguments: {include_honorably_discharged: "1"})
      end

      run = MaintenanceTasks::Run.last
      assert_predicate run, :succeeded?
      assert_equal 2, run.tick_count
      [@member, retired].each { |user| assert_equal "new coat", user.reload.service_coat.read }
    end

    test "replaces an existing coat" do
      draw_coats("old coat")
      GenerateServiceCoatJob.perform_now(@member)
      draw_coats("new coat")

      @task.process(@member)

      assert_equal "new coat", @member.reload.service_coat.read
    end

    test "carries on after a coat that cannot be drawn" do
      stub_request(:post, GENERATOR).to_return({status: 500}, {status: 500},
        {status: 200, body: "coat", headers: {"Content-Type" => "image/png"}},
        {status: 500}, {status: 500})

      assert_nothing_raised { 5.times { @task.process(@member) } }
      assert_requested :post, GENERATOR, times: 5
    end

    test "stops when the generator keeps failing" do
      stub_request(:post, GENERATOR).to_return(status: 500)
      2.times { @task.process(@member) }

      assert_raises(GenerateServiceCoatJob::ServiceCoatGenerationError) do
        @task.process(@member)
      end
    end

    private

    def draw_coats(image)
      stub_request(:post, GENERATOR)
        .to_return(status: 200, body: image, headers: {"Content-Type" => "image/png"})
    end

    def honorably_discharged_user
      create(:user).tap { |user| create(:discharge, user: user, type: :honorable) }
    end
  end
end
