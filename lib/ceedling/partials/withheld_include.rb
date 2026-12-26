# =========================================================================
#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# =========================================================================

require 'ceedling/includes/includes'

module Partials
  # Stands in a generated header where the module's real header would be included, for one that
  # could answer wrongly there (see Partializer#searched_header).
  #
  # Leaving the real header out isn't enough, since another header may still include it. The
  # compile stops where one already has. After that, the real header's own guard keeps it out.
  # Without a guard nothing tells or prevents either, so the compile always stops.
  class WithheldInclude < UserInclude
    # @param guard  [String, nil] The real header's include guard
    # @param marker [String] Defined by the first of the module's generated headers, which claims
    #   the guard, so the next doesn't take that for the real header
    def initialize(filepath, guard:, marker:)
      super( filepath )
      @guard  = guard
      @marker = marker
    end

    def to_s()
      error = "#error \"The real header #{filename} can't be read beside this one\""
      return error if @guard.nil?

      return "#ifndef #{@marker}\n#define #{@marker}\n#ifdef #{@guard}\n#{error}\n#endif\n#define #{@guard}\n#endif"
    end

    # It includes nothing, so no search path has to reach it
    def spelled_by(_search, **)
      return self
    end
  end
end
