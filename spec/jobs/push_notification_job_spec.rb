# frozen_string_literal: true

RSpec.describe PushNotificationJob do
  def message = { title: "Hi", body: "Hello", path: "/" }

  it "delivers the notification to the subscription" do
    subscription = create(:push_subscription)
    push_service = stub_request(:post, subscription.endpoint)

    described_class.perform_now(subscription, **message)

    expect(push_service).to have_been_requested
  end

  it "skips a subscription the user is logged out of" do
    subscription = create(:push_subscription, active: false)
    push_service = stub_request(:post, subscription.endpoint)

    described_class.perform_now(subscription, **message)

    expect(push_service).not_to have_been_requested
  end

  it "is discarded when the subscription was removed" do
    subscription = create(:push_subscription)
    described_class.perform_later(subscription, **message)
    subscription.destroy!

    expect { perform_enqueued_jobs }.not_to raise_error
  end
end
