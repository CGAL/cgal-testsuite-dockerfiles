ARG base_image=cgal/testsuite-docker:archlinux-clang
FROM ${base_image} AS cgal-common

ENV CGAL_TEST_PLATFORM="ArchLinux-clang-CXX20-Release"
ENV CGAL_SUMMARY_NAME="ArchLinux-basedevel-clang-CXX20"
ENV CGAL_CMAKE_FLAGS="(\"-DCMAKE_CXX_FLAGS_DEBUG="" \" \"-DCMAKE_C_COMPILER:FILEPATH=/bin/clang\" \"-DCMAKE_CXX_COMPILER:FILEPATH=/bin/clang++\" \"-DCMAKE_CXX_FLAGS=-Wall -O3 -std=c++20\" \"-DCMAKE_PREFIX_PATH=/usr/local/boost\")" CXX=/bin/clang++ CC=/bin/clang
ENV INIT_FILE=/tmp/init.cmake
COPY init.cmake /tmp/init.cmake

RUN git clone -b develop --depth=1 --shallow-submodules --recursive https://github.com/boostorg/boost.git && \
        cd boost && git submodule update && \
        ./bootstrap.sh --with-toolset=clang --prefix=/usr/local/boost --with-libraries=container,filesystem,serialization,iostreams,program_options,thread && \
        ./b2 -d0 install -j4 && \
        cd .. && rm -rf boost

# OR-Tools
RUN git clone --depth 1 -b v9.15 https://github.com/google/or-tools.git /or-tools \
 && cmake -S /or-tools -B /or-tools/build -DCMAKE_BUILD_TYPE=Release -DBUILD_DEPS=ON \
          -DBUILD_SAMPLES=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF \
 && cmake --build /or-tools/build --parallel "$(nproc)" \
 && cmake --install /or-tools/build \
 && rm -rf /or-tools


LABEL org.cgal.releases_to_ignore="^(4|5\\.0)"

FROM cgal-common AS cgal-base
ARG dockerfile_url
ARG image_tag
ENV DOCKERFILE_URL=$dockerfile_url
ENV IMAGE_TAG=$image_tag

FROM cgal-common AS cgal-toolbox
ARG dockerfile_url
ARG image_tag
ENV DOCKERFILE_URL=$dockerfile_url
ENV IMAGE_TAG=$image_tag

LABEL com.github.containers.toolbox="true" \
      name="cgal-toolbox" \
      usage="This image is meant to be used with the toolbox command"

COPY --from=root ArchLinux/toolbox-setup.sh /tmp/toolbox-setup.sh
RUN sh /tmp/toolbox-setup.sh && rm /tmp/toolbox-setup.sh
