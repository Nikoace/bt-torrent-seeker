class SubscriptionsController < ApplicationController
  def index
    @subscriptions = Subscription.includes(:anime).order(created_at: :desc)
  end

  def create
    @subscription = Subscription.new(subscription_params)
    @subscription.keyword ||= @subscription.anime&.title_cn.presence || @subscription.anime&.title

    if @subscription.save
      redirect_back fallback_location: subscriptions_path,
                    notice: t("subscriptions.flash.subscribed", title: @subscription.anime.title_cn)
    else
      redirect_back fallback_location: root_path,
                    alert: t("subscriptions.flash.subscribe_failed", errors: @subscription.errors.full_messages.join(", "))
    end
  end

  def update
    @subscription = Subscription.find(params[:id])
    @subscription.update!(active: params[:subscription][:active])
    redirect_to subscriptions_path, notice: t("subscriptions.flash.updated")
  end

  def destroy
    Subscription.find(params[:id]).destroy
    redirect_to subscriptions_path, notice: t("subscriptions.flash.deleted")
  end

  private

  def subscription_params
    params.require(:subscription).permit(:anime_id, :keyword, :sub_group, :resolution, :active)
  end
end
