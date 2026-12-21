module Admin
  class JobsController < BaseController
    def index
      authorize [ :admin, :job ], :index?
      @jobs_supported = ActiveRecord::Base.connection.table_exists?("solid_queue_jobs") rescue false
      @failed_jobs = []
      @recent_jobs = []
      if @jobs_supported
        @failed_jobs = SolidQueue::FailedExecution.limit(50).order(created_at: :desc) rescue []
        @recent_jobs = SolidQueue::Job.limit(50).order(created_at: :desc) rescue []
      end
    end
  end
end
