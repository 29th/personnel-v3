require "test_helper"

module Manage
  class UsersControllerTest < ActionDispatch::IntegrationTest
    include ActiveJob::TestHelper

    setup do
      unit = create(:unit)
      create(:permission, abbr: "manage", unit: unit)
      create(:permission, abbr: "profile_edit_any", unit: unit)

      @user = create(:user)
      create(:assignment, user: @user, unit: unit)

      @subject = create(:user)

      sign_in_as @user
      clear_enqueued_jobs
    end

    test "renaming a user updates forum display name and regenerates coat" do
      assert_enqueued_with(job: UpdateDiscourseDisplayNameJob, args: [@subject]) do
        assert_enqueued_with(job: GenerateServiceCoatJob, args: [@subject]) do
          patch manage_user_url(@subject), params: {
            user: {last_name: "Zulu"}
          }
        end
      end

      assert_equal "Zulu", @subject.reload.last_name
    end

    test "changing attributes not shown on the forum does not enqueue jobs" do
      patch manage_user_url(@subject), params: {
        user: {first_name: "Newname"}
      }

      assert_equal "Newname", @subject.reload.first_name
      assert_no_enqueued_jobs
    end

    test "redraws a member's service coat" do
      generator_request = stub_request(:post, "#{Settings.service_coat_generator.base_url.internal}/")
        .to_return(status: 200, body: "new coat", headers: {"Content-Type" => "image/png"})

      get manage_user_url(@subject)
      assert_select "a[href=?][data-method=post]", redraw_service_coat_manage_user_path(@subject)

      post redraw_service_coat_manage_user_url(@subject)

      assert_redirected_to manage_user_url(@subject)
      assert_equal "Service coat redrawn", flash[:notice]
      assert_requested generator_request
      assert_equal "new coat", @subject.reload.service_coat.read
    end

    test "says so when the service coat cannot be redrawn" do
      generator = "#{Settings.service_coat_generator.base_url.internal}/"

      stub_request(:post, generator).to_return(status: 500)
      post redraw_service_coat_manage_user_url(@subject)
      assert_redirected_to manage_user_url(@subject)
      assert_match(/could not be redrawn/, flash[:alert])

      stub_request(:post, generator).to_timeout
      post redraw_service_coat_manage_user_url(@subject)
      assert_redirected_to manage_user_url(@subject)
      assert_match(/could not be redrawn/, flash[:alert])

      assert_nil @subject.reload.service_coat
    end

    test "only redraws a service coat for someone who may edit the member" do
      unit = create(:unit)
      create(:permission, abbr: "manage", unit: unit)
      viewer = create(:user)
      create(:assignment, user: viewer, unit: unit)
      sign_in_as viewer
      generator_request = stub_request(:post, "#{Settings.service_coat_generator.base_url.internal}/")

      get manage_user_url(@subject)
      assert_response :success
      assert_select "a[href=?]", redraw_service_coat_manage_user_path(@subject), count: 0

      post redraw_service_coat_manage_user_url(@subject)

      assert_not_requested generator_request
    end
  end
end
