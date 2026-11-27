FROM ubuntu:noble AS rbenvubuntu

# Install packages for building ruby
RUN apt-get update && apt-get upgrade -y
RUN apt-get install -y --allow-downgrades --allow-remove-essential --allow-change-held-packages autoconf bison build-essential g++ libssl-dev libyaml-dev libreadline-dev zlib1g-dev libncurses-dev libffi-dev libgdbm-dev rustc
RUN apt-get install -y --allow-downgrades --allow-remove-essential --allow-change-held-packages curl git
RUN apt-get clean

FROM rbenvubuntu AS rbenvbuilder
# Install rbenv, ruby-build and rbenv-default-gems
RUN git clone https://github.com/sstephenson/rbenv.git /usr/local/rbenv
RUN git clone https://github.com/sstephenson/ruby-build.git /usr/local/rbenv/plugins/ruby-build
RUN git clone https://github.com/sstephenson/rbenv-default-gems.git /usr/local/rbenv/plugins/rbenv-default-gems
RUN git clone https://github.com/rkh/rbenv-update.git /usr/local/rbenv/plugins/rbenv-update

# config
ENV PATH="/usr/local/rbenv/bin:$PATH"
ENV RBENV_ROOT="/usr/local/rbenv"
# ENV CONFIGURE_OPTS="--disable-install-doc --with-arch=i686 --enable-shared"
# ENV CONFIGURE_OPTS="--disable-install-doc"
# Build ruby with YJIT (requires rustc >= 1.58 at build time only)
ENV RUBY_CONFIGURE_OPTS="--enable-yjit"

RUN echo 'eval "$(rbenv init -)"' >> /etc/profile.d/rbenv.sh # or /etc/profile
RUN echo 'eval "$(rbenv init -)"' >> /root/.bashrc
# configure gem install
# RUN echo 'gem: --no-rdoc --no-ri' >> /root/.gemrc
ADD ./build_packages.sh /root/build_packages.sh
ADD ./.gemrc /root/.gemrc

FROM rbenvbuilder AS rbenvinstaller
# Install multiple versions of ruby
ADD ./versions.txt /root/versions.txt
ADD ./gems.txt /usr/local/rbenv/default-gems

# build
RUN /usr/local/rbenv/plugins/ruby-build/install.sh
RUN rbenv update
RUN xargs -L 1 rbenv install < /root/versions.txt
# RUN bash -l -c 'for v in $(cat /root/versions.txt); do rbenv global $v; rbenv exec gem update; done'

# create package
RUN rbenv global $(head -n 1 /root/versions.txt)
RUN rbenv exec gem update
RUN rbenv exec gem install fpm
CMD sh /root/build_packages.sh
